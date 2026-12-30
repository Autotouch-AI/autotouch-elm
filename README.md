# Autotouch Elm SDK

[![CI](https://github.com/Autotouch-AI/autotouch-elm/actions/workflows/ci.yml/badge.svg)](https://github.com/Autotouch-AI/autotouch-elm/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

Official Elm 0.19 client for the [Autotouch AI](https://www.autotouch.ai) REST API.

Autotouch is the outbound harness that puts account research, buying signals, verified emails and mobile numbers, multichannel sequences, a parallel dialer (up to 6 lines at once), and a unified inbox in one workspace—so both AI agents and reps work from the full context, whether you automate outreach or keep rep approval in the loop.

- **Full REST API coverage** — auth checks, leads CRUD, scalar-only updates, contact channels, company CRUD, search queries, and canonical bulk deletes.
- **Standard Elm dependencies only** — built on `elm/core`, `elm/http`, and `elm/json`.
- **Typed inputs, encoders, and decoders** — inspect and test request payloads directly with `elm-explorations/test`.

## Installation

```bash
elm install Autotouch-AI/autotouch-elm
```

## Authentication

Generate a scoped Developer API Key in [Autotouch](https://app.autotouch.ai) (**Settings -> Developer API Keys**). See the [Autotouch REST API documentation](https://www.autotouch.ai/docs/api) for required scopes (`leads:read`, `leads:write`, `companies:read`, `companies:write`).

Create a client configuration with your API key (defaults to `https://app.autotouch.ai/api`):

```elm
import Autotouch
import Http

type Msg
    = GotAuth (Result Http.Error Autotouch.AuthCheck)

checkKey : String -> Cmd Msg
checkKey apiKey =
    let
        cfg =
            Autotouch.config apiKey
    in
    Autotouch.checkAuth cfg GotAuth
```

## Quickstart

### Leads

```elm
import Autotouch
import Http
import Json.Decode as Decode

type Msg
    = LeadCreated (Result Http.Error Autotouch.Lead)
    | LeadFetched (Result Http.Error Autotouch.Lead)
    | LeadUpdated (Result Http.Error Autotouch.Lead)
    | ChannelsAdded (Result Http.Error Decode.Value)
    | LeadsQueried (Result Http.Error Decode.Value)
    | LeadsDeleted (Result Http.Error Decode.Value)

createLeadCmd : Autotouch.Config -> Cmd Msg
createLeadCmd cfg =
    let
        base =
            Autotouch.emptyCreateLead
    in
    Autotouch.createLead cfg
        { base
            | email = Just "alex@acme.com"
            , firstName = Just "Alex"
            , lastName = Just "Rivera"
            , title = Just "VP of Sales"
            , companyName = Just "Acme Corp"
            , companyDomain = Just "acme.com"
            , leadStatus = Just "qualified"
        }
        LeadCreated

updateLeadCmd : Autotouch.Config -> String -> Cmd Msg
updateLeadCmd cfg leadId =
    let
        base =
            Autotouch.emptyUpdateLead
    in
    -- Updates scalar profile fields only (PUT /leads/{id})
    Autotouch.updateLead cfg
        leadId
        { base
            | title = Just "SVP of Sales"
            , leadStatus = Just "active"
        }
        LeadUpdated

addChannelsCmd : Autotouch.Config -> String -> Cmd Msg
addChannelsCmd cfg leadId =
    Autotouch.addLeadContactChannels cfg
        leadId
        { emails = [ "alex.rivera@acme.com" ]
        , phones = [ "+14155550199" ]
        }
        ChannelsAdded

queryLeadsCmd : Autotouch.Config -> Cmd Msg
queryLeadsCmd cfg =
    let
        base =
            Autotouch.defaultLeadQuery
    in
    Autotouch.queryLeads cfg
        { base
            | search = Just "Acme"
            , limit = 25
            , includeCount = Just True
        }
        LeadsQueried

deleteLeadsCmd : Autotouch.Config -> List String -> Cmd Msg
deleteLeadsCmd cfg ids =
    Autotouch.deleteLeads cfg ids LeadsDeleted
```

### Companies

```elm
import Autotouch
import Http
import Json.Decode as Decode

type Msg
    = CompanyCreated (Result Http.Error Autotouch.Company)
    | CompanyFetched (Result Http.Error Autotouch.Company)
    | CompanyUpdated (Result Http.Error Autotouch.Company)
    | CompaniesQueried (Result Http.Error Decode.Value)
    | CompaniesDeleted (Result Http.Error Decode.Value)

createCompanyCmd : Autotouch.Config -> Cmd Msg
createCompanyCmd cfg =
    let
        base =
            Autotouch.emptyCreateCompany "Acme Corp"
    in
    -- employee_count is serialized as a string (POST /companies/)
    Autotouch.createCompany cfg
        { base
            | domain = Just "acme.com"
            , industry = Just "B2B Software"
            , employeeCount = Just "120"
        }
        CompanyCreated

updateCompanyCmd : Autotouch.Config -> String -> Cmd Msg
updateCompanyCmd cfg companyId =
    let
        base =
            Autotouch.emptyUpdateCompany
    in
    -- domain is immutable and omitted automatically (PATCH /companies/{id})
    Autotouch.updateCompany cfg
        companyId
        { base
            | industry = Just "Enterprise Software"
            , employeeCount = Just "150"
        }
        CompanyUpdated

queryCompaniesCmd : Autotouch.Config -> Cmd Msg
queryCompaniesCmd cfg =
    let
        base =
            Autotouch.defaultCompanyQuery
    in
    Autotouch.queryCompanies cfg
        { base
            | search = Just "Acme"
            , qualifiedOnly = False
            , limit = 25
        }
        CompaniesQueried

deleteCompaniesCmd : Autotouch.Config -> List String -> Cmd Msg
deleteCompaniesCmd cfg ids =
    Autotouch.deleteCompanies cfg ids CompaniesDeleted
```

## Development

```bash
elm make --docs=docs.json
rm -f docs.json
elm-test
```

## Links

- Website: [https://www.autotouch.ai](https://www.autotouch.ai)
- API Documentation: [https://www.autotouch.ai/docs/api](https://www.autotouch.ai/docs/api)
- Source: [https://github.com/Autotouch-AI/autotouch-elm](https://github.com/Autotouch-AI/autotouch-elm)
- Support: `support@autotouch.ai`

## License

MIT — see [LICENSE](LICENSE).
