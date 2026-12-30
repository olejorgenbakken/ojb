"""Makes the language model for the search by description in Backrow smaller, and in the form that Core ML reads.
For https://github.com/olejorgenbakken/ojb/issues/433. The model is bge-small-en-v1.5, MIT, by BAAI.
Needs torch, transformers and coremltools."""
import argparse, pathlib
import coremltools as ct
import coremltools.optimize.coreml as smaller
import numpy as np
import torch
from transformers import AutoModel

LONGEST = 64


class Meaning(torch.nn.Module):
    """384 numbers for a text, of length one."""

    def __init__(self, model):
        super().__init__()
        self.model = model

    def forward(self, words):
        first = self.model(input_ids=words, attention_mask=torch.ones_like(words)).last_hidden_state[:, 0]
        return first / first.norm(dim=1, keepdim=True)


def main():
    a = argparse.ArgumentParser(description=__doc__)
    a.add_argument("--model", type=pathlib.Path, required=True, help="directory with the model from Hugging Face")
    a.add_argument("--out", type=pathlib.Path, required=True, help="the .mlpackage to write")
    options = a.parse_args()
    bert = AutoModel.from_pretrained(options.model, attn_implementation="eager", add_pooling_layer=False)
    # Nothing is hidden, since there is one text. The numbers that would say so are too large for 16 bits.
    bert.get_extended_attention_mask = lambda *_, **__: None
    model = Meaning(bert).eval()
    example = torch.randint(1000, 2000, (1, 12))
    traced = torch.jit.trace(model, example)
    length = ct.RangeDim(3, LONGEST, 12)
    made = ct.convert(
        traced,
        inputs=[ct.TensorType("words", (1, length), np.int32)],
        outputs=[ct.TensorType("meaning", dtype=np.float32)],
        minimum_deployment_target=ct.target.iOS18,
        compute_units=ct.ComputeUnit.CPU_ONLY,
    )
    config = smaller.OptimizationConfig(smaller.OpLinearQuantizerConfig(mode="linear_symmetric"))
    made = smaller.linear_quantize_weights(made, config)
    made.author, made.license = "BAAI, changed to 8 bits", "MIT"
    made.save(str(options.out))


if __name__ == "__main__":
    main()
