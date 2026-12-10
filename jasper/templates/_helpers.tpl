{{/*
Expand the name of the chart.
*/}}
{{- define "jasper.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "jasper.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "jasper.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "jasper.labels" -}}
helm.sh/chart: {{ include "jasper.chart" . }}
{{ include "jasper.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "jasper.selectorLabels" -}}
app.kubernetes.io/name: {{ include "jasper.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}
{{- define "jasper.workload.selectorLabels" -}}
app.kubernetes.io/name: {{ include "jasper.name" . }}-workload
app.kubernetes.io/instance: {{ .Release.Name }}-workload
{{- end }}
{{- define "jasper.ssh.selectorLabels" -}}
app.kubernetes.io/name: {{ include "jasper.name" . }}-ssh
app.kubernetes.io/instance: {{ .Release.Name }}-ssh
{{- end }}
{{/*
Create the name of the SSH service account.
*/}}
{{- define "jasper.ssh.serviceAccountName" -}}
{{- printf "%s-ssh" (include "jasper.fullname" . | trunc 59 | trimSuffix "-") }}
{{- end }}
{{- define "jasper.sshController.selectorLabels" -}}
app.kubernetes.io/name: {{ printf "%s-ssh-controller" (include "jasper.name" .) | trunc 63 | trimSuffix "-" }}
app.kubernetes.io/instance: {{ printf "%s-ssh-controller" .Release.Name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- define "jasper.cache.selectorLabels" -}}
app.kubernetes.io/name: {{ include "jasper.name" . }}-cache
app.kubernetes.io/instance: {{ .Release.Name }}-cache
{{- end }}

{{/*
Create the name of the service account to use
*/}}
{{- define "jasper.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "jasper.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
Format a value for an environment variable. Lists are comma separated.
*/}}
{{- define "jasper.envValue" -}}
{{- if kindIs "slice" . }}
{{- $items := list }}
{{- range . }}{{ $items = append $items (include "jasper.envValue" .) }}{{ end }}
{{- join "," $items }}
{{- else if kindIs "float64" . }}
{{- if eq . (floor .) }}{{ int64 . }}{{ else }}{{ . }}{{ end }}
{{- else }}
{{- . }}
{{- end }}
{{- end }}

{{/*
Jasper override environment variables (JASPER_OVERRIDE_*).
Optional overrides are only set when not null or empty.
*/}}
{{- define "jasper.overrideEnv" -}}
{{- $sec := .Values.config.override.security | default dict }}
{{- $srv := .Values.config.override.server | default dict }}
- name: JASPER_OVERRIDE_SECURITY_MODE
  value: {{ $sec.mode | default "" | quote }}
- name: JASPER_OVERRIDE_SECURITY_CLIENT_ID
  value: {{ $sec.clientId | default "" | quote }}
{{- if $sec.clientSecret }}
- name: JASPER_OVERRIDE_SECURITY_BASE64_SECRET
  valueFrom:
    secretKeyRef:
      name: jasper-jwt-config
      key: override
{{- end }}
{{- if $sec.secret }}
- name: JASPER_OVERRIDE_SECURITY_SECRET
  valueFrom:
    secretKeyRef:
      name: jasper-jwt-config
      key: overrideSecret
{{- end }}
- name: JASPER_OVERRIDE_SECURITY_JWKS_URI
  value: {{ $sec.jwksUri | default "" | quote }}
- name: JASPER_OVERRIDE_SECURITY_USERNAME_CLAIM
  value: {{ $sec.usernameClaim | default "" | quote }}
- name: JASPER_OVERRIDE_SECURITY_TOKEN_ENDPOINT
  value: {{ $sec.tokenEndpoint | default "" | quote }}
- name: JASPER_OVERRIDE_SECURITY_SCIM_ENDPOINT
  value: {{ $sec.scimEndpoint | default "" | quote }}
{{- $optional := list
  (list $sec "verifiedEmailClaim" "SECURITY_VERIFIED_EMAIL_CLAIM")
  (list $sec "defaultUser" "SECURITY_DEFAULT_USER")
  (list $sec "maxRequestsPeriod" "SECURITY_MAX_REQUESTS_PERIOD")
  (list $sec "maxConcurrentRequests" "SECURITY_MAX_CONCURRENT_REQUESTS")
  (list $sec "maxConcurrentScripts" "SECURITY_MAX_CONCURRENT_SCRIPTS")
  (list $srv "emailHost" "SERVER_EMAIL_HOST")
  (list $srv "maxSources" "SERVER_MAX_SOURCES")
  (list $srv "fuzzySearch" "SERVER_FUZZY_SEARCH")
  (list $srv "modSeals" "SERVER_MOD_SEALS")
  (list $srv "editorSeals" "SERVER_EDITOR_SEALS")
  (list $srv "cursorSeals" "SERVER_CURSOR_SEALS")
  (list $srv "audit" "SERVER_AUDIT")
  (list $srv "webOrigins" "SERVER_WEB_ORIGINS")
  (list $srv "maxReplEntityBatch" "SERVER_MAX_REPL_ENTITY_BATCH")
  (list $srv "sshOrigins" "SERVER_SSH_ORIGINS")
  (list $srv "keyType" "SERVER_KEY_TYPE")
  (list $srv "keySize" "SERVER_KEY_SIZE")
  (list $srv "maxPushEntityBatch" "SERVER_MAX_PUSH_ENTITY_BATCH")
  (list $srv "maxPullEntityBatch" "SERVER_MAX_PULL_ENTITY_BATCH")
  (list $srv "scriptSelectors" "SERVER_SCRIPT_SELECTORS")
  (list $srv "scriptWhitelist" "SERVER_SCRIPT_WHITELIST")
  (list $srv "hostWhitelist" "SERVER_HOST_WHITELIST")
  (list $srv "hostBlacklist" "SERVER_HOST_BLACKLIST")
  (list $srv "maxRequestsPeriod" "SERVER_MAX_REQUESTS_PERIOD")
  (list $srv "maxConcurrentScripts" "SERVER_MAX_CONCURRENT_SCRIPTS")
  (list $srv "maxConcurrentReplication" "SERVER_MAX_CONCURRENT_REPLICATION")
  (list $srv "maxConcurrentFetch" "SERVER_MAX_CONCURRENT_FETCH")
  (list $srv "storage" "SERVER_STORAGE")
  (list $srv "storageBucket" "SERVER_STORAGE_BUCKET")
}}
{{- range $optional }}
{{- $values := index . 0 }}
{{- $key := index . 1 }}
{{- if hasKey $values $key }}
{{- $v := index $values $key }}
{{- if and (not (kindIs "invalid" $v)) (or (kindIs "slice" $v) (ne (toString $v) "")) }}
- name: JASPER_OVERRIDE_{{ index . 2 }}
  value: {{ include "jasper.envValue" $v | quote }}
{{- end }}
{{- end }}
{{- end }}
{{- if kindIs "slice" $srv.storageRoutes }}
{{- if not $srv.storageRoutes }}
- name: JASPER_OVERRIDE_SERVER_STORAGE_ROUTES
  value: ""
{{- end }}
{{- range $i, $route := $srv.storageRoutes }}
{{- range $key, $env := dict "storage" "STORAGE" "bucket" "BUCKET" "namespaces" "NAMESPACES" "tenants" "TENANTS" "cdnBaseUrl" "CDN_BASE_URL" }}
{{- if and (hasKey $route $key) (not (kindIs "invalid" (index $route $key))) }}
- name: JASPER_OVERRIDE_SERVER_STORAGE_ROUTES_{{ $i }}_{{ $env }}
  value: {{ include "jasper.envValue" (index $route $key) | quote }}
{{- end }}
{{- end }}
{{- end }}
{{- end }}
{{- end }}
