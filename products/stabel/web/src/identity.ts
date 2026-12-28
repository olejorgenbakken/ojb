declare global {
  interface ImportMetaEnv {
    readonly VITE_ADDRESS?: string;
    readonly VITE_PHONE?: string;
  }
}

/**
 * The address and the telephone number are set where the site is built and not here, since what
 * is in git stays there after it is changed.
 */
export const identity = {
  appName: "Stabel",
  domain: "stabel.app",
  name: "Ole Jørgen Bakken",
  address: import.meta.env.VITE_ADDRESS,
  phone: import.meta.env.VITE_PHONE,
  supportEmail: "help@stabel.app",
};
