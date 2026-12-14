import { withPluginApi } from "discourse/lib/plugin-api";
import WhodisPostInviter from "../components/whodis-post-inviter.gjs";

export default {
  name: "whodis",

  initialize() {
    withPluginApi((api) => {
      api.addTrackedPostProperties("whodis_invited_by");
      api.renderAfterWrapperOutlet(
        "post-meta-data-poster-name",
        WhodisPostInviter
      );
    });
  },
};
