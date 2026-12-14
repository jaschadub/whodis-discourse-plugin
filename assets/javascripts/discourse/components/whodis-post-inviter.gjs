import { userPath } from "discourse/lib/url";
import { i18n } from "discourse-i18n";

const WhodisPostInviter = <template>
  {{#if @outletArgs.post.whodis_invited_by}}
    <span class="whodis-post-inviter">
      {{i18n "whodis.post_invited_by"}}
      <a
        data-user-card={{@outletArgs.post.whodis_invited_by}}
        href={{userPath @outletArgs.post.whodis_invited_by}}
      >@{{@outletArgs.post.whodis_invited_by}}</a>
    </span>
  {{/if}}
</template>;

export default WhodisPostInviter;
