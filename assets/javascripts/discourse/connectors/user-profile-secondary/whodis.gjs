import { userPath } from "discourse/lib/url";
import { i18n } from "discourse-i18n";

export default <template>
  {{#if @outletArgs.model.whodis_invitees.length}}
    <div class="whodis-invitees">
      <dt>{{i18n "whodis.invited"}}</dt>
      <dd>
        {{#each @outletArgs.model.whodis_invitees as |invitee|}}
          <a
            data-user-card={{invitee.username}}
            href={{userPath invitee.username}}
          >{{invitee.username}}</a>
        {{/each}}
      </dd>
    </div>
  {{/if}}
</template>
