module Autotouch exposing
    ( Config
    , defaultBaseUrl
    , config
    , withBaseUrl
    , withTimeout
    , baseUrl
    , endpointUrl
    , AuthCheck
    , checkAuth
    , authCheckDecoder
    , Lead
    , CreateLeadInput
    , emptyCreateLead
    , UpdateLeadInput
    , emptyUpdateLead
    , ContactChannelsInput
    , LeadQuery
    , defaultLeadQuery
    , createLead
    , getLead
    , updateLead
    , addLeadContactChannels
    , queryLeads
    , deleteLeads
    , encodeCreateLead
    , encodeUpdateLead
    , encodeContactChannels
    , encodeLeadQuery
    , encodeDeleteSelection
    , leadDecoder
    , Company
    , CreateCompanyInput
    , emptyCreateCompany
    , UpdateCompanyInput
    , emptyUpdateCompany
    , CompanyQuery
    , defaultCompanyQuery
    , createCompany
    , getCompany
    , updateCompany
    , queryCompanies
    , deleteCompanies
    , encodeCreateCompany
    , encodeUpdateCompany
    , encodeCompanyQuery
    , companyDecoder
    )

{-| Official Elm 0.19 client for the [Autotouch AI](https://www.autotouch.ai) REST API.

Autotouch is the AI-first sales engagement platform for growing sales teams. AI
agents research accounts, find verified emails and mobiles, build sequences and
queue parallel-dialer calls. Reps approve every email and message before it goes
out, and have the conversations.


# Configuration

@docs Config, defaultBaseUrl, config, withBaseUrl, withTimeout, baseUrl, endpointUrl


# Authentication

@docs AuthCheck, checkAuth, authCheckDecoder


# Leads

@docs Lead, CreateLeadInput, emptyCreateLead, UpdateLeadInput, emptyUpdateLead
@docs ContactChannelsInput, LeadQuery, defaultLeadQuery
@docs createLead, getLead, updateLead, addLeadContactChannels, queryLeads, deleteLeads
@docs encodeCreateLead, encodeUpdateLead, encodeContactChannels, encodeLeadQuery, encodeDeleteSelection, leadDecoder


# Companies

@docs Company, CreateCompanyInput, emptyCreateCompany, UpdateCompanyInput, emptyUpdateCompany
@docs CompanyQuery, defaultCompanyQuery
@docs createCompany, getCompany, updateCompany, queryCompanies, deleteCompanies
@docs encodeCreateCompany, encodeUpdateCompany, encodeCompanyQuery, companyDecoder

-}

import Http
import Json.Decode as Decode
import Json.Encode as Encode



-- CONFIGURATION


{-| Configuration for authenticating and targeting the Autotouch REST API.
-}
type Config
    = Config
        { apiKey : String
        , baseUrl : String
        , timeout : Maybe Float
        }


{-| Default Autotouch REST API base URL (`"https://app.autotouch.ai/api"`).
-}
defaultBaseUrl : String
defaultBaseUrl =
    "https://app.autotouch.ai/api"


{-| Create a [`Config`](#Config) using your Autotouch Developer API key and
[`defaultBaseUrl`](#defaultBaseUrl).
-}
config : String -> Config
config apiKey =
    Config
        { apiKey = String.trim apiKey
        , baseUrl = defaultBaseUrl
        , timeout = Nothing
        }


{-| Override the API base URL on a [`Config`](#Config). Trailing slashes are
trimmed automatically.
-}
withBaseUrl : String -> Config -> Config
withBaseUrl customUrl (Config inner) =
    let
        cleaned =
            customUrl
                |> String.trim
                |> stripTrailingSlashes
    in
    Config
        { inner
            | baseUrl =
                if String.isEmpty cleaned then
                    defaultBaseUrl

                else
                    cleaned
        }


{-| Set an optional HTTP request timeout in milliseconds on a [`Config`](#Config).
-}
withTimeout : Float -> Config -> Config
withTimeout timeoutMs (Config inner) =
    Config
        { inner
            | timeout =
                if timeoutMs > 0 then
                    Just timeoutMs

                else
                    Nothing
        }


{-| Return the normalized base URL configured on a [`Config`](#Config).
-}
baseUrl : Config -> String
baseUrl (Config inner) =
    inner.baseUrl


{-| Build the full URL for an API path relative to [`baseUrl`](#baseUrl).
-}
endpointUrl : Config -> String -> String
endpointUrl (Config inner) path =
    let
        normalizedPath =
            if String.startsWith "/" path then
                path

            else
                "/" ++ path
    in
    inner.baseUrl ++ normalizedPath



-- AUTHENTICATION


{-| Response returned by `GET /auth/check`.
-}
type alias AuthCheck =
    { authenticated : Bool
    , userId : Maybe String
    , organizationId : Maybe String
    , raw : Decode.Value
    }


{-| Verify the configured Bearer API key via `GET /auth/check`.
-}
checkAuth : Config -> (Result Http.Error AuthCheck -> msg) -> Cmd msg
checkAuth cfg toMsg =
    sendRequest cfg
        { method = "GET"
        , path = "/auth/check"
        , body = Http.emptyBody
        , expect = Http.expectJson toMsg authCheckDecoder
        }


{-| Decode a `GET /auth/check` JSON response into an [`AuthCheck`](#AuthCheck).
-}
authCheckDecoder : Decode.Decoder AuthCheck
authCheckDecoder =
    Decode.map4 AuthCheck
        (Decode.oneOf
            [ Decode.field "authenticated" Decode.bool
            , Decode.field "ok" Decode.bool
            , Decode.succeed True
            ]
        )
        (optionalStringField "user_id")
        (optionalStringField "organization_id")
        Decode.value



-- LEADS


{-| A lead record returned by the Autotouch REST API.
-}
type alias Lead =
    { id : String
    , email : Maybe String
    , firstName : Maybe String
    , lastName : Maybe String
    , title : Maybe String
    , companyName : Maybe String
    , companyDomain : Maybe String
    , leadStatus : Maybe String
    , raw : Decode.Value
    }


{-| Input payload for creating a lead via `POST /leads/`.
-}
type alias CreateLeadInput =
    { email : Maybe String
    , firstName : Maybe String
    , lastName : Maybe String
    , title : Maybe String
    , companyName : Maybe String
    , companyDomain : Maybe String
    , leadStatus : Maybe String
    , phone : Maybe String
    , linkedinUrl : Maybe String
    , extraFields : List ( String, Encode.Value )
    }


{-| Empty [`CreateLeadInput`](#CreateLeadInput) record for record-update syntax.
-}
emptyCreateLead : CreateLeadInput
emptyCreateLead =
    { email = Nothing
    , firstName = Nothing
    , lastName = Nothing
    , title = Nothing
    , companyName = Nothing
    , companyDomain = Nothing
    , leadStatus = Nothing
    , phone = Nothing
    , linkedinUrl = Nothing
    , extraFields = []
    }


{-| Scalar profile update payload for `PUT /leads/{id}`.

Contact channel fields (`email`, `email_addresses`, `phone`, `phone_number`,
`primary_phone`, `phone_numbers`) are intentionally omitted from `PUT /leads/{id}`;
use [`addLeadContactChannels`](#addLeadContactChannels) to attach emails or
phone numbers.
-}
type alias UpdateLeadInput =
    { firstName : Maybe String
    , lastName : Maybe String
    , title : Maybe String
    , companyName : Maybe String
    , companyDomain : Maybe String
    , leadStatus : Maybe String
    , linkedinUrl : Maybe String
    , extraScalarFields : List ( String, Encode.Value )
    }


{-| Empty [`UpdateLeadInput`](#UpdateLeadInput) record for record-update syntax.
-}
emptyUpdateLead : UpdateLeadInput
emptyUpdateLead =
    { firstName = Nothing
    , lastName = Nothing
    , title = Nothing
    , companyName = Nothing
    , companyDomain = Nothing
    , leadStatus = Nothing
    , linkedinUrl = Nothing
    , extraScalarFields = []
    }


{-| Additional email addresses and phone numbers for `POST /leads/{id}/contact-channels`.
-}
type alias ContactChannelsInput =
    { emails : List String
    , phones : List String
    }


{-| Search, filter, and pagination parameters for `POST /leads/query`.
-}
type alias LeadQuery =
    { search : Maybe String
    , filter : Maybe Encode.Value
    , sort : Maybe Encode.Value
    , limit : Int
    , cursor : Maybe String
    , includeCount : Maybe Bool
    , includeResearchData : Maybe Bool
    , visibleColumns : List String
    }


{-| Default [`LeadQuery`](#LeadQuery) with `limit = 25`.
-}
defaultLeadQuery : LeadQuery
defaultLeadQuery =
    { search = Nothing
    , filter = Nothing
    , sort = Nothing
    , limit = 25
    , cursor = Nothing
    , includeCount = Nothing
    , includeResearchData = Nothing
    , visibleColumns = []
    }


{-| Create a lead via `POST /leads/`.
-}
createLead : Config -> CreateLeadInput -> (Result Http.Error Lead -> msg) -> Cmd msg
createLead cfg input toMsg =
    sendRequest cfg
        { method = "POST"
        , path = "/leads/"
        , body = Http.jsonBody (encodeCreateLead input)
        , expect = Http.expectJson toMsg leadDecoder
        }


{-| Fetch a single lead by ID via `GET /leads/{id}`.
-}
getLead : Config -> String -> (Result Http.Error Lead -> msg) -> Cmd msg
getLead cfg leadId toMsg =
    sendRequest cfg
        { method = "GET"
        , path = "/leads/" ++ encodePathSegment (String.trim leadId)
        , body = Http.emptyBody
        , expect = Http.expectJson toMsg leadDecoder
        }


{-| Update scalar profile fields on an existing lead via `PUT /leads/{id}`.
-}
updateLead : Config -> String -> UpdateLeadInput -> (Result Http.Error Lead -> msg) -> Cmd msg
updateLead cfg leadId input toMsg =
    sendRequest cfg
        { method = "PUT"
        , path = "/leads/" ++ encodePathSegment (String.trim leadId)
        , body = Http.jsonBody (encodeUpdateLead input)
        , expect = Http.expectJson toMsg leadDecoder
        }


{-| Attach additional email addresses or phone numbers to a lead via
`POST /leads/{id}/contact-channels`.
-}
addLeadContactChannels : Config -> String -> ContactChannelsInput -> (Result Http.Error Decode.Value -> msg) -> Cmd msg
addLeadContactChannels cfg leadId input toMsg =
    sendRequest cfg
        { method = "POST"
        , path = "/leads/" ++ encodePathSegment (String.trim leadId) ++ "/contact-channels"
        , body = Http.jsonBody (encodeContactChannels input)
        , expect = Http.expectJson toMsg Decode.value
        }


{-| Search, filter, and paginate leads via `POST /leads/query`.
-}
queryLeads : Config -> LeadQuery -> (Result Http.Error Decode.Value -> msg) -> Cmd msg
queryLeads cfg query toMsg =
    sendRequest cfg
        { method = "POST"
        , path = "/leads/query"
        , body = Http.jsonBody (encodeLeadQuery query)
        , expect = Http.expectJson toMsg Decode.value
        }


{-| Delete one or more leads by ID via `POST /leads/delete` using the canonical
`{"selection": {"mode": "ids", "ids": [...]}}` payload.
-}
deleteLeads : Config -> List String -> (Result Http.Error Decode.Value -> msg) -> Cmd msg
deleteLeads cfg leadIds toMsg =
    sendRequest cfg
        { method = "POST"
        , path = "/leads/delete"
        , body = Http.jsonBody (encodeDeleteSelection leadIds)
        , expect = Http.expectJson toMsg Decode.value
        }


{-| Encode a [`CreateLeadInput`](#CreateLeadInput) into a JSON object for `POST /leads/`.
-}
encodeCreateLead : CreateLeadInput -> Encode.Value
encodeCreateLead input =
    let
        standardFields =
            List.filterMap identity
                [ maybeStringField "email" input.email
                , maybeStringField "first_name" input.firstName
                , maybeStringField "last_name" input.lastName
                , maybeStringField "title" input.title
                , maybeStringField "company_name" input.companyName
                , maybeStringField "company_domain" input.companyDomain
                , maybeStringField "lead_status" input.leadStatus
                , maybeStringField "phone" input.phone
                , maybeStringField "linkedin_url" input.linkedinUrl
                ]
    in
    Encode.object (standardFields ++ input.extraFields)


{-| Encode an [`UpdateLeadInput`](#UpdateLeadInput) into a scalar-only JSON
object for `PUT /leads/{id}`. Contact channel keys (`email`, `email_addresses`,
`phone`, `phone_number`, `primary_phone`, `phone_numbers`) are stripped from
`extraScalarFields`.
-}
encodeUpdateLead : UpdateLeadInput -> Encode.Value
encodeUpdateLead input =
    let
        standardFields =
            List.filterMap identity
                [ maybeStringField "first_name" input.firstName
                , maybeStringField "last_name" input.lastName
                , maybeStringField "title" input.title
                , maybeStringField "company_name" input.companyName
                , maybeStringField "company_domain" input.companyDomain
                , maybeStringField "lead_status" input.leadStatus
                , maybeStringField "linkedin_url" input.linkedinUrl
                ]

        safeExtra =
            List.filter (\( key, _ ) -> not (isContactChannelKey key)) input.extraScalarFields
    in
    Encode.object (standardFields ++ safeExtra)


{-| Encode a [`ContactChannelsInput`](#ContactChannelsInput) into a JSON object
for `POST /leads/{id}/contact-channels`.
-}
encodeContactChannels : ContactChannelsInput -> Encode.Value
encodeContactChannels input =
    let
        cleanEmails =
            cleanNonEmptyStrings input.emails

        cleanPhones =
            cleanNonEmptyStrings input.phones
    in
    Encode.object
        (List.filterMap identity
            [ if List.isEmpty cleanEmails then
                Nothing

              else
                Just ( "emails", Encode.list Encode.string cleanEmails )
            , if List.isEmpty cleanPhones then
                Nothing

              else
                Just ( "phones", Encode.list Encode.string cleanPhones )
            ]
        )


{-| Encode a [`LeadQuery`](#LeadQuery) into a JSON object for `POST /leads/query`.
-}
encodeLeadQuery : LeadQuery -> Encode.Value
encodeLeadQuery query =
    let
        safeLimit =
            max 1 query.limit

        paginationFields =
            ( "limit", Encode.int safeLimit )
                :: List.filterMap identity
                    [ maybeTrimmedStringField "cursor" query.cursor ]

        visibleCols =
            cleanNonEmptyStrings query.visibleColumns
    in
    Encode.object
        (( "pagination", Encode.object paginationFields )
            :: List.filterMap identity
                [ maybeTrimmedStringField "search" query.search
                , Maybe.map (\val -> ( "filter", val )) query.filter
                , Maybe.map (\val -> ( "sort", val )) query.sort
                , Maybe.map (\b -> ( "include_count", Encode.bool b )) query.includeCount
                , Maybe.map (\b -> ( "include_research_data", Encode.bool b )) query.includeResearchData
                , if List.isEmpty visibleCols then
                    Nothing

                  else
                    Just ( "visible_columns", Encode.list Encode.string visibleCols )
                ]
        )


{-| Encode a list of IDs into the canonical Autotouch bulk-delete payload:
`{"selection": {"mode": "ids", "ids": [...]}}`.
-}
encodeDeleteSelection : List String -> Encode.Value
encodeDeleteSelection ids =
    let
        cleanIds =
            cleanNonEmptyStrings ids
    in
    Encode.object
        [ ( "selection"
          , Encode.object
                [ ( "mode", Encode.string "ids" )
                , ( "ids", Encode.list Encode.string cleanIds )
                ]
          )
        ]


{-| Decode a lead JSON object into a [`Lead`](#Lead).
-}
leadDecoder : Decode.Decoder Lead
leadDecoder =
    Decode.succeed Lead
        |> andMap (Decode.oneOf [ Decode.field "id" Decode.string, Decode.field "_id" Decode.string, Decode.succeed "" ])
        |> andMap primaryEmailDecoder
        |> andMap (optionalStringField "first_name")
        |> andMap (optionalStringField "last_name")
        |> andMap (optionalStringField "title")
        |> andMap (optionalStringField "company_name")
        |> andMap (optionalStringField "company_domain")
        |> andMap (optionalStringField "lead_status")
        |> andMap Decode.value



-- COMPANIES


{-| A company record returned by the Autotouch REST API.
-}
type alias Company =
    { id : String
    , name : Maybe String
    , domain : Maybe String
    , industry : Maybe String
    , employeeCount : Maybe String
    , raw : Decode.Value
    }


{-| Input payload for creating a company via `POST /companies/`.

Note that `employee_count` is serialized as a JSON string as required by the
Autotouch REST API.
-}
type alias CreateCompanyInput =
    { name : String
    , domain : Maybe String
    , industry : Maybe String
    , employeeCount : Maybe String
    , website : Maybe String
    , linkedinUrl : Maybe String
    , extraFields : List ( String, Encode.Value )
    }


{-| Construct a [`CreateCompanyInput`](#CreateCompanyInput) with a company name
and empty optional fields.
-}
emptyCreateCompany : String -> CreateCompanyInput
emptyCreateCompany companyName =
    { name = companyName
    , domain = Nothing
    , industry = Nothing
    , employeeCount = Nothing
    , website = Nothing
    , linkedinUrl = Nothing
    , extraFields = []
    }


{-| Input payload for updating mutable company fields via `PATCH /companies/{id}`.

`domain` is immutable on update and is omitted automatically from both typed
fields and `extraFields`.
-}
type alias UpdateCompanyInput =
    { name : Maybe String
    , industry : Maybe String
    , employeeCount : Maybe String
    , website : Maybe String
    , linkedinUrl : Maybe String
    , extraFields : List ( String, Encode.Value )
    }


{-| Empty [`UpdateCompanyInput`](#UpdateCompanyInput) record for record-update syntax.
-}
emptyUpdateCompany : UpdateCompanyInput
emptyUpdateCompany =
    { name = Nothing
    , industry = Nothing
    , employeeCount = Nothing
    , website = Nothing
    , linkedinUrl = Nothing
    , extraFields = []
    }


{-| Search, filter, and pagination parameters for `POST /companies/query`.
-}
type alias CompanyQuery =
    { search : Maybe String
    , qualifiedOnly : Bool
    , filter : Maybe Encode.Value
    , sort : Maybe String
    , order : Maybe String
    , limit : Int
    , offset : Maybe Int
    , cursor : Maybe String
    , includeMemory : Maybe Bool
    , columns : List String
    }


{-| Default [`CompanyQuery`](#CompanyQuery) with `qualifiedOnly = False` and `limit = 25`.
-}
defaultCompanyQuery : CompanyQuery
defaultCompanyQuery =
    { search = Nothing
    , qualifiedOnly = False
    , filter = Nothing
    , sort = Nothing
    , order = Nothing
    , limit = 25
    , offset = Nothing
    , cursor = Nothing
    , includeMemory = Nothing
    , columns = []
    }


{-| Create a company via `POST /companies/`.
-}
createCompany : Config -> CreateCompanyInput -> (Result Http.Error Company -> msg) -> Cmd msg
createCompany cfg input toMsg =
    sendRequest cfg
        { method = "POST"
        , path = "/companies/"
        , body = Http.jsonBody (encodeCreateCompany input)
        , expect = Http.expectJson toMsg companyDecoder
        }


{-| Fetch a single company by ID via `GET /companies/{id}`.
-}
getCompany : Config -> String -> (Result Http.Error Company -> msg) -> Cmd msg
getCompany cfg companyId toMsg =
    sendRequest cfg
        { method = "GET"
        , path = "/companies/" ++ encodePathSegment (String.trim companyId)
        , body = Http.emptyBody
        , expect = Http.expectJson toMsg companyDecoder
        }


{-| Update mutable fields on a company via `PATCH /companies/{id}`. `domain` is
always omitted.
-}
updateCompany : Config -> String -> UpdateCompanyInput -> (Result Http.Error Company -> msg) -> Cmd msg
updateCompany cfg companyId input toMsg =
    sendRequest cfg
        { method = "PATCH"
        , path = "/companies/" ++ encodePathSegment (String.trim companyId)
        , body = Http.jsonBody (encodeUpdateCompany input)
        , expect = Http.expectJson toMsg companyDecoder
        }


{-| Search, filter, and paginate companies via `POST /companies/query`.
-}
queryCompanies : Config -> CompanyQuery -> (Result Http.Error Decode.Value -> msg) -> Cmd msg
queryCompanies cfg query toMsg =
    sendRequest cfg
        { method = "POST"
        , path = "/companies/query"
        , body = Http.jsonBody (encodeCompanyQuery query)
        , expect = Http.expectJson toMsg Decode.value
        }


{-| Delete one or more companies by ID via `POST /companies/delete` using the
canonical `{"selection": {"mode": "ids", "ids": [...]}}` payload.
-}
deleteCompanies : Config -> List String -> (Result Http.Error Decode.Value -> msg) -> Cmd msg
deleteCompanies cfg companyIds toMsg =
    sendRequest cfg
        { method = "POST"
        , path = "/companies/delete"
        , body = Http.jsonBody (encodeDeleteSelection companyIds)
        , expect = Http.expectJson toMsg Decode.value
        }


{-| Encode a [`CreateCompanyInput`](#CreateCompanyInput) into a JSON object for
`POST /companies/` with `employee_count` serialized as a string.
-}
encodeCreateCompany : CreateCompanyInput -> Encode.Value
encodeCreateCompany input =
    let
        standardFields =
            ( "name", Encode.string input.name )
                :: List.filterMap identity
                    [ maybeStringField "domain" input.domain
                    , maybeStringField "industry" input.industry
                    , maybeStringField "employee_count" input.employeeCount
                    , maybeStringField "website" input.website
                    , maybeStringField "linkedin_url" input.linkedinUrl
                    ]
    in
    Encode.object (standardFields ++ input.extraFields)


{-| Encode an [`UpdateCompanyInput`](#UpdateCompanyInput) into a JSON object for
`PATCH /companies/{id}`. Any `"domain"` entry in `extraFields` is stripped.
-}
encodeUpdateCompany : UpdateCompanyInput -> Encode.Value
encodeUpdateCompany input =
    let
        standardFields =
            List.filterMap identity
                [ maybeStringField "name" input.name
                , maybeStringField "industry" input.industry
                , maybeStringField "employee_count" input.employeeCount
                , maybeStringField "website" input.website
                , maybeStringField "linkedin_url" input.linkedinUrl
                ]

        safeExtra =
            List.filter (\( key, _ ) -> key /= "domain") input.extraFields
    in
    Encode.object (standardFields ++ safeExtra)


{-| Encode a [`CompanyQuery`](#CompanyQuery) into a JSON object for `POST /companies/query`.
-}
encodeCompanyQuery : CompanyQuery -> Encode.Value
encodeCompanyQuery query =
    let
        safeLimit =
            max 1 query.limit

        cleanCols =
            cleanNonEmptyStrings query.columns
    in
    Encode.object
        ([ ( "qualified_only", Encode.bool query.qualifiedOnly )
         , ( "limit", Encode.int safeLimit )
         ]
            ++ List.filterMap identity
                [ maybeTrimmedStringField "search" query.search
                , Maybe.map (\val -> ( "filter", val )) query.filter
                , maybeTrimmedStringField "sort" query.sort
                , maybeTrimmedStringField "order" query.order
                , Maybe.map (\n -> ( "offset", Encode.int n )) query.offset
                , maybeTrimmedStringField "cursor" query.cursor
                , Maybe.map (\b -> ( "include_memory", Encode.bool b )) query.includeMemory
                , if List.isEmpty cleanCols then
                    Nothing

                  else
                    Just ( "columns", Encode.list Encode.string cleanCols )
                ]
        )


{-| Decode a company JSON object into a [`Company`](#Company).
-}
companyDecoder : Decode.Decoder Company
companyDecoder =
    Decode.map6 Company
        (Decode.oneOf [ Decode.field "id" Decode.string, Decode.field "_id" Decode.string, Decode.succeed "" ])
        (optionalStringField "name")
        (optionalStringField "domain")
        (optionalStringField "industry")
        (optionalStringOrIntField "employee_count")
        Decode.value



-- INTERNAL HELPERS


sendRequest :
    Config
    ->
        { method : String
        , path : String
        , body : Http.Body
        , expect : Http.Expect msg
        }
    -> Cmd msg
sendRequest ((Config inner) as cfg) spec =
    Http.request
        { method = spec.method
        , headers =
            [ Http.header "Authorization" ("Bearer " ++ inner.apiKey)
            , Http.header "Accept" "application/json"
            ]
        , url = endpointUrl cfg spec.path
        , body = spec.body
        , expect = spec.expect
        , timeout = inner.timeout
        , tracker = Nothing
        }


stripTrailingSlashes : String -> String
stripTrailingSlashes value =
    if String.endsWith "/" value then
        stripTrailingSlashes (String.dropRight 1 value)

    else
        value


isContactChannelKey : String -> Bool
isContactChannelKey key =
    List.member key
        [ "email"
        , "email_addresses"
        , "phone"
        , "phone_number"
        , "primary_phone"
        , "phone_numbers"
        ]


cleanNonEmptyStrings : List String -> List String
cleanNonEmptyStrings items =
    items
        |> List.map String.trim
        |> List.filter (not << String.isEmpty)


maybeStringField : String -> Maybe String -> Maybe ( String, Encode.Value )
maybeStringField key maybeVal =
    Maybe.map (\val -> ( key, Encode.string val )) maybeVal


maybeTrimmedStringField : String -> Maybe String -> Maybe ( String, Encode.Value )
maybeTrimmedStringField key maybeVal =
    maybeVal
        |> Maybe.map String.trim
        |> Maybe.andThen
            (\trimmed ->
                if String.isEmpty trimmed then
                    Nothing

                else
                    Just ( key, Encode.string trimmed )
            )


andMap : Decode.Decoder a -> Decode.Decoder (a -> b) -> Decode.Decoder b
andMap decoderVal decoderFn =
    Decode.map2 (<|) decoderFn decoderVal


optionalStringField : String -> Decode.Decoder (Maybe String)
optionalStringField fieldName =
    Decode.oneOf
        [ Decode.field fieldName (Decode.nullable Decode.string)
        , Decode.succeed Nothing
        ]


optionalStringOrIntField : String -> Decode.Decoder (Maybe String)
optionalStringOrIntField fieldName =
    Decode.oneOf
        [ Decode.field fieldName
            (Decode.nullable
                (Decode.oneOf
                    [ Decode.string
                    , Decode.map String.fromInt Decode.int
                    ]
                )
            )
        , Decode.succeed Nothing
        ]


primaryEmailDecoder : Decode.Decoder (Maybe String)
primaryEmailDecoder =
    Decode.oneOf
        [ Decode.field "email" Decode.string
            |> Decode.map
                (\addr ->
                    let
                        trimmed =
                            String.trim addr
                    in
                    if String.isEmpty trimmed then
                        Nothing

                    else
                        Just trimmed
                )
        , Decode.field "email_addresses" (Decode.list emailAddressEntryDecoder)
            |> Decode.map selectPrimaryEmail
        , Decode.succeed Nothing
        ]


emailAddressEntryDecoder : Decode.Decoder { address : String, isPrimary : Bool }
emailAddressEntryDecoder =
    Decode.oneOf
        [ Decode.string |> Decode.map (\s -> { address = String.trim s, isPrimary = False })
        , Decode.map2 (\addr primary -> { address = String.trim addr, isPrimary = primary })
            (Decode.oneOf
                [ Decode.field "address" Decode.string
                , Decode.field "email" Decode.string
                , Decode.succeed ""
                ]
            )
            (Decode.oneOf
                [ Decode.field "is_primary" Decode.bool
                , Decode.field "primary" Decode.bool
                , Decode.succeed False
                ]
            )
        ]


selectPrimaryEmail : List { address : String, isPrimary : Bool } -> Maybe String
selectPrimaryEmail entries =
    let
        nonEmpty =
            List.filter (\e -> not (String.isEmpty e.address)) entries
    in
    case List.filter .isPrimary nonEmpty of
        firstPrimary :: _ ->
            Just firstPrimary.address

        [] ->
            nonEmpty
                |> List.head
                |> Maybe.map .address


encodePathSegment : String -> String
encodePathSegment segment =
    segment
        |> String.toList
        |> List.map encodeChar
        |> String.concat


encodeChar : Char -> String
encodeChar ch =
    let
        code =
            Char.toCode ch
    in
    if isUnreserved code then
        String.fromChar ch

    else if code < 128 then
        percentHex code

    else if code < 2048 then
        percentHex (192 + (code // 64))
            ++ percentHex (128 + modBy 64 code)

    else if code < 65536 then
        percentHex (224 + (code // 4096))
            ++ percentHex (128 + modBy 64 (code // 64))
            ++ percentHex (128 + modBy 64 code)

    else
        percentHex (240 + (code // 262144))
            ++ percentHex (128 + modBy 64 (code // 4096))
            ++ percentHex (128 + modBy 64 (code // 64))
            ++ percentHex (128 + modBy 64 code)


isUnreserved : Int -> Bool
isUnreserved code =
    (code >= 65 && code <= 90)
        || (code >= 97 && code <= 122)
        || (code >= 48 && code <= 57)
        || code
        == 45
        || code
        == 46
        || code
        == 95
        || code
        == 126


percentHex : Int -> String
percentHex byte =
    "%" ++ hexDigit (byte // 16) ++ hexDigit (modBy 16 byte)


hexDigit : Int -> String
hexDigit n =
    case n of
        0 ->
            "0"

        1 ->
            "1"

        2 ->
            "2"

        3 ->
            "3"

        4 ->
            "4"

        5 ->
            "5"

        6 ->
            "6"

        7 ->
            "7"

        8 ->
            "8"

        9 ->
            "9"

        10 ->
            "A"

        11 ->
            "B"

        12 ->
            "C"

        13 ->
            "D"

        14 ->
            "E"

        _ ->
            "F"
