import { userPath } from "discourse/lib/url";
import { i18n } from "discourse-i18n";

export default <template>
  <div class="user-card-metadata-outlet whodis" ...attributes>
    {{#if @outletArgs.user.whodis_invited_by}}
      <span class="whodis-card-inviter">
        <span class="desc">{{i18n "whodis.invited_by"}}</span>
        <a
          data-user-card={{@outletArgs.user.whodis_invited_by.username}}
          href={{userPath @outletArgs.user.whodis_invited_by.username}}
        >{{@outletArgs.user.whodis_invited_by.username}}</a>
      </span>
    {{/if}}
    {{#if @outletArgs.user.whodis_invitees.length}}
      <span class="whodis-card-invited">
        <span class="desc">{{i18n "whodis.invited"}}</span>
        <span>{{@outletArgs.user.whodis_invitees.length}}</span>
      </span>
    {{/if}}
  </div>
</template>
