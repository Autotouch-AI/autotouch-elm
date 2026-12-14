module AutotouchTest exposing (suite)

import Autotouch
import Expect
import Json.Decode as Decode
import Json.Encode as Encode
import Test exposing (Test, describe, test)


suite : Test
suite =
    describe "Autotouch"
        [ describe "Config"
            [ test "defaults to https://app.autotouch.ai/api" <|
                \_ ->
                    Autotouch.config "test-key"
                        |> Autotouch.baseUrl
                        |> Expect.equal "https://app.autotouch.ai/api"
            , test "strips trailing slashes on custom base URL" <|
                \_ ->
                    Autotouch.config "test-key"
                        |> Autotouch.withBaseUrl "https://sandbox.example.com/api///"
                        |> Autotouch.baseUrl
                        |> Expect.equal "https://sandbox.example.com/api"
            , test "builds normalized endpoint URLs" <|
                \_ ->
                    Autotouch.config "test-key"
                        |> (\cfg -> Autotouch.endpointUrl cfg "leads/query")
                        |> Expect.equal "https://app.autotouch.ai/api/leads/query"
            ]
        , describe "Auth"
            [ test "decodes GET /auth/check response" <|
                \_ ->
                    let
                        json =
                            """{"authenticated":true,"user_id":"usr_1","organization_id":"org_9"}"""
                    in
                    case Decode.decodeString Autotouch.authCheckDecoder json of
                        Ok auth ->
                            Expect.all
                                [ \a -> Expect.equal True a.authenticated
                                , \a -> Expect.equal (Just "usr_1") a.userId
                                , \a -> Expect.equal (Just "org_9") a.organizationId
                                ]
                                auth

                        Err err ->
                            Expect.fail (Decode.errorToString err)
            ]
        , describe "Leads encoders and decoders"
            [ test "encodes POST /leads/ payload" <|
                \_ ->
                    let
                        input =
                            Autotouch.emptyCreateLead

                        encoded =
                            Autotouch.encodeCreateLead
                                { input
                                    | email = Just "alex@acme.com"
                                    , firstName = Just "Alex"
                                    , lastName = Just "Rivera"
                                    , title = Just "VP of Sales"
                                    , companyName = Just "Acme Corp"
                                    , companyDomain = Just "acme.com"
                                    , leadStatus = Just "qualified"
                                }
                    in
                    Decode.decodeValue
                        (Decode.map3 (\e f l -> ( e, f, l ))
                            (Decode.field "email" Decode.string)
                            (Decode.field "first_name" Decode.string)
                            (Decode.field "company_domain" Decode.string)
                        )
                        encoded
                        |> Expect.equal (Ok ( "alex@acme.com", "Alex", "acme.com" ))
            , test "encodes PUT /leads/{id} payload with scalar fields only and strips contact channel keys" <|
                \_ ->
                    let
                        input =
                            Autotouch.emptyUpdateLead

                        encoded =
                            Autotouch.encodeUpdateLead
                                { input
                                    | title = Just "SVP of Sales"
                                    , leadStatus = Just "active"
                                    , extraScalarFields =
                                        [ ( "email", Encode.string "blocked@acme.com" )
                                        , ( "phone", Encode.string "+14155550100" )
                                        , ( "phone_numbers", Encode.list Encode.string [ "+14155550100" ] )
                                        , ( "custom_tier", Encode.string "enterprise" )
                                        ]
                                }
                    in
                    Expect.all
                        [ \v ->
                            Decode.decodeValue (Decode.field "title" Decode.string) v
                                |> Expect.equal (Ok "SVP of Sales")
                        , \v ->
                            Decode.decodeValue (Decode.field "custom_tier" Decode.string) v
                                |> Expect.equal (Ok "enterprise")
                        , \v ->
                            Decode.decodeValue (Decode.maybe (Decode.field "email" Decode.string)) v
                                |> Expect.equal (Ok Nothing)
                        , \v ->
                            Decode.decodeValue (Decode.maybe (Decode.field "phone" Decode.string)) v
                                |> Expect.equal (Ok Nothing)
                        , \v ->
                            Decode.decodeValue (Decode.maybe (Decode.field "phone_numbers" Decode.value)) v
                                |> Expect.equal (Ok Nothing)
                        ]
                        encoded
            , test "encodes POST /leads/{id}/contact-channels payload" <|
                \_ ->
                    let
                        encoded =
                            Autotouch.encodeContactChannels
                                { emails = [ " alex.rivera@acme.com ", "" ]
                                , phones = [ "+14155550199" ]
                                }
                    in
                    Decode.decodeValue
                        (Decode.map2 Tuple.pair
                            (Decode.field "emails" (Decode.list Decode.string))
                            (Decode.field "phones" (Decode.list Decode.string))
                        )
                        encoded
                        |> Expect.equal (Ok ( [ "alex.rivera@acme.com" ], [ "+14155550199" ] ))
            , test "encodes POST /leads/query payload" <|
                \_ ->
                    let
                        base =
                            Autotouch.defaultLeadQuery

                        encoded =
                            Autotouch.encodeLeadQuery
                                { base
                                    | search = Just "Acme"
                                    , limit = 50
                                    , cursor = Just "cur_2"
                                    , includeCount = Just True
                                }
                    in
                    Decode.decodeValue
                        (Decode.map4 (\s l c ic -> { search = s, limit = l, cursor = c, includeCount = ic })
                            (Decode.field "search" Decode.string)
                            (Decode.at [ "pagination", "limit" ] Decode.int)
                            (Decode.at [ "pagination", "cursor" ] Decode.string)
                            (Decode.field "include_count" Decode.bool)
                        )
                        encoded
                        |> Expect.equal (Ok { search = "Acme", limit = 50, cursor = "cur_2", includeCount = True })
            , test "encodes canonical POST /leads/delete selection payload" <|
                \_ ->
                    Autotouch.encodeDeleteSelection [ "lead_1", " lead_2 ", "" ]
                        |> Decode.decodeValue
                            (Decode.map2 Tuple.pair
                                (Decode.at [ "selection", "mode" ] Decode.string)
                                (Decode.at [ "selection", "ids" ] (Decode.list Decode.string))
                            )
                        |> Expect.equal (Ok ( "ids", [ "lead_1", "lead_2" ] ))
            , test "decodes lead with email_addresses array choosing primary email" <|
                \_ ->
                    let
                        json =
                            """{"id":"lead_42","first_name":"Alex","email_addresses":[{"address":"secondary@acme.com","is_primary":false},{"address":"primary@acme.com","is_primary":true}]}"""
                    in
                    case Decode.decodeString Autotouch.leadDecoder json of
                        Ok lead ->
                            Expect.all
                                [ \l -> Expect.equal "lead_42" l.id
                                , \l -> Expect.equal (Just "primary@acme.com") l.email
                                , \l -> Expect.equal (Just "Alex") l.firstName
                                ]
                                lead

                        Err err ->
                            Expect.fail (Decode.errorToString err)
            ]
        , describe "Companies encoders and decoders"
            [ test "encodes POST /companies/ payload with employee_count as string" <|
                \_ ->
                    let
                        base =
                            Autotouch.emptyCreateCompany "Acme Corp"

                        encoded =
                            Autotouch.encodeCreateCompany
                                { base
                                    | domain = Just "acme.com"
                                    , industry = Just "B2B Software"
                                    , employeeCount = Just "120"
                                }
                    in
                    Decode.decodeValue
                        (Decode.map3 (\n d e -> ( n, d, e ))
                            (Decode.field "name" Decode.string)
                            (Decode.field "domain" Decode.string)
                            (Decode.field "employee_count" Decode.string)
                        )
                        encoded
                        |> Expect.equal (Ok ( "Acme Corp", "acme.com", "120" ))
            , test "encodes PATCH /companies/{id} omitting domain" <|
                \_ ->
                    let
                        base =
                            Autotouch.emptyUpdateCompany

                        encoded =
                            Autotouch.encodeUpdateCompany
                                { base
                                    | industry = Just "Enterprise Software"
                                    , employeeCount = Just "150"
                                    , extraFields =
                                        [ ( "domain", Encode.string "should-be-omitted.com" )
                                        , ( "hq_city", Encode.string "New York" )
                                        ]
                                }
                    in
                    Expect.all
                        [ \v ->
                            Decode.decodeValue (Decode.field "industry" Decode.string) v
                                |> Expect.equal (Ok "Enterprise Software")
                        , \v ->
                            Decode.decodeValue (Decode.field "employee_count" Decode.string) v
                                |> Expect.equal (Ok "150")
                        , \v ->
                            Decode.decodeValue (Decode.field "hq_city" Decode.string) v
                                |> Expect.equal (Ok "New York")
                        , \v ->
                            Decode.decodeValue (Decode.maybe (Decode.field "domain" Decode.string)) v
                                |> Expect.equal (Ok Nothing)
                        ]
                        encoded
            , test "encodes POST /companies/query payload" <|
                \_ ->
                    let
                        base =
                            Autotouch.defaultCompanyQuery

                        encoded =
                            Autotouch.encodeCompanyQuery
                                { base
                                    | search = Just "Acme"
                                    , qualifiedOnly = True
                                    , limit = 10
                                }
                    in
                    Decode.decodeValue
                        (Decode.map3 (\s q l -> ( s, q, l ))
                            (Decode.field "search" Decode.string)
                            (Decode.field "qualified_only" Decode.bool)
                            (Decode.field "limit" Decode.int)
                        )
                        encoded
                        |> Expect.equal (Ok ( "Acme", True, 10 ))
            , test "decodes company with numeric or string employee_count" <|
                \_ ->
                    let
                        json =
                            """{"id":"co_99","name":"Acme Corp","domain":"acme.com","employee_count":150}"""
                    in
                    case Decode.decodeString Autotouch.companyDecoder json of
                        Ok co ->
                            Expect.all
                                [ \c -> Expect.equal "co_99" c.id
                                , \c -> Expect.equal (Just "Acme Corp") c.name
                                , \c -> Expect.equal (Just "150") c.employeeCount
                                ]
                                co

                        Err err ->
                            Expect.fail (Decode.errorToString err)
            ]
        ]
