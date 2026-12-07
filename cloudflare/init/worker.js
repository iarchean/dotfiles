// https://archeanz.com/init -> dotfiles install.sh on GitHub (main)
// 部署: cd ~/dotfiles/cloudflare/init && npx wrangler deploy
const SCRIPT = "https://raw.githubusercontent.com/iarchean/dotfiles/main/install.sh";

export default {
  fetch() {
    return Response.redirect(SCRIPT, 302);
  },
};
