/** How much of the whole there is. The number is beside it, or is its label. */
export function Ring(props: { share: number; label?: string }) {
  const lines = () => (
    <>
      <circle cx="12" cy="12" r="9" />
      <circle
        cx="12"
        cy="12"
        r="9"
        pathLength="100"
        stroke-dasharray={`${String(props.share)} 100`}
      />
    </>
  );
  return props.label === undefined ? (
    <svg data-ring viewBox="0 0 24 24" aria-hidden="true">
      {lines()}
    </svg>
  ) : (
    <svg data-ring viewBox="0 0 24 24" role="img" aria-label={props.label}>
      {lines()}
    </svg>
  );
}
