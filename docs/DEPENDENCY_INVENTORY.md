# Locked dependency inventory

Generated with `py tools/research/dependency_audit.py` after `flutter pub get`. Use `--check` to detect stale inventory and notices. Raw SHA-256 identifies the exact local evidence in the resolved SDK/package cache. Runtime tree includes target-specific implementation packages and build hooks. The lockfile identifies hosted archives. Flutter SDK subpackages may inherit the root Flutter license. License families describe root evidence; nested notices and bundled binaries require reconciliation for each released target.

| Package | Resolved version | Scope | Root evidence | License file SHA-256 |
|---|---|---|---|---|
| android_file_picker | 2.2.2 | runtime tree | MIT family | `12f7222de745bab3710ba88b59f33484ca423aa5e1deac9e56ed946706d5abab` |
| archive | 4.7.1 | development | MIT family | `32f97d332eae7453ec4079858e6f1d74be85beeb6d3881068b47d02a379cccea` |
| args | 2.7.0 | runtime tree | BSD-3-Clause family | `dfb09c74e29386cd3e2719f32d4995d59526179753931d31840757c77fbf2791` |
| async | 2.13.1 | runtime tree | BSD-3-Clause family | `ff15faa32a2e638107b7789592b14426162a75ba620044ee2340a20ec6ce5e73` |
| audio_service | 0.18.19 | runtime tree | MIT family | `9cad5d44e82dccb45ceb822e16932e3a127db1960dc68b0e49a33ba7ab62477f` |
| audio_service_platform_interface | 0.1.3 | runtime tree | MIT family | `160f8768e3bbab986314ac5cc28043bd49c131809c63b34ddc1c4511500aac84` |
| audio_service_web | 0.1.4 | runtime tree | MIT family | `ec9b14bdd5e74617c4c51770cb9df4cea156a82e05867df7ae36049f252f31a9` |
| audio_session | 0.2.4 | runtime tree | MIT family | `2568490c678ba27cc8a405238637c4ba76adc632232f05dc1c36cbf59381dba4` |
| boolean_selector | 2.1.2 | development | BSD-3-Clause family | `b71519245009a3b8f126196a5408ec031e216e8e0d985085958c6543f82a8a2a` |
| characters | 1.4.1 | runtime tree | BSD-3-Clause family | `0371d1da6a57fb791db29d29b95333429205f51f3cb2eb3a0c12d91838a38744` |
| cli_util | 0.6.2 | development | BSD-3-Clause family | `ff15faa32a2e638107b7789592b14426162a75ba620044ee2340a20ec6ce5e73` |
| clock | 1.1.3 | runtime tree | Apache-2.0 | `58d1e17ffe5109a7ae296caafcadfdbe6a7d176f0bc4ab01e12a689b0499d8bd` |
| code_assets | 2.2.0 | runtime tree | BSD-3-Clause family | `21ae23b0b9ff67a2dc75ab085d1e8db8ac548c5faf370af17f28dd2ef3b52b7b` |
| collection | 1.19.1 | runtime tree | BSD-3-Clause family | `ff15faa32a2e638107b7789592b14426162a75ba620044ee2340a20ec6ce5e73` |
| console | 4.1.0 | development | MIT family | `a0024969db2bfe1b7a977ce6e8bbe6d28cb5fe2f1fef0d9619288e9314e6742f` |
| cross_file | 0.3.5+5 | runtime tree | BSD-3-Clause family | `420f7739f169097f0aad1242045169cd643c8f1d94e62866fad265ae4c369b7d` |
| crypto | 3.0.8 | runtime tree | BSD-3-Clause family | `ad6a71997da90924b2cfb1fb47ec46537f70faf469efe016168794ae45ed6888` |
| cupertino_ui | 1.1.7 | runtime tree | BSD-3-Clause family | `420f7739f169097f0aad1242045169cd643c8f1d94e62866fad265ae4c369b7d` |
| dbus | 0.8.1 | runtime tree | MPL-2.0 | `1f256ecad192880510e84ad60474eab7589218784b9a50bc7ceee34c2b91f1d5` |
| fake_async | 1.3.3 | development | Apache-2.0 | `58d1e17ffe5109a7ae296caafcadfdbe6a7d176f0bc4ab01e12a689b0499d8bd` |
| ffi | 2.2.0 | runtime tree | BSD-3-Clause family | `0371d1da6a57fb791db29d29b95333429205f51f3cb2eb3a0c12d91838a38744` |
| ffi_leak_tracker | 0.1.2 | runtime tree | BSD-3-Clause family | `332f290333e64ed007b4f59aeeebd8fd3ceaadfbfa226a6cf2a3ab1583281624` |
| file | 7.0.1 | runtime tree | BSD-3-Clause family | `f6df86b1412172537273e8e80ee2fb8a66aa7307ce0b39ea5ddab47ca41b8c49` |
| file_picker | 13.3.0 | runtime tree | MIT family | `6278994817bd65fa32404e53c3a62a09d824d3f9a71f7fadcaca3e4f02641d66` |
| file_picker_darwin | 2.5.2 | runtime tree | MIT family | `12f7222de745bab3710ba88b59f33484ca423aa5e1deac9e56ed946706d5abab` |
| file_picker_linux | 2.0.5 | runtime tree | MIT family | `12f7222de745bab3710ba88b59f33484ca423aa5e1deac9e56ed946706d5abab` |
| file_picker_platform_interface | 4.3.0 | runtime tree | MIT family | `12f7222de745bab3710ba88b59f33484ca423aa5e1deac9e56ed946706d5abab` |
| file_picker_web | 4.2.2 | runtime tree | MIT family | `12f7222de745bab3710ba88b59f33484ca423aa5e1deac9e56ed946706d5abab` |
| fixnum | 1.1.1 | runtime tree | BSD-3-Clause family | `ff0b91d4f3c32b25cb6ec84985e8da89b0ba2a2b2f7eef353cda5e5423a20390` |
| flutter | 0.0.0 | runtime tree | BSD-3-Clause family | `a598db94b6290ffbe10b5ecf911057b6a943351c727fdda9e5f2891d68700a20` |
| flutter_cache_manager | 3.5.0 | runtime tree | MIT family | `c18c2b23af83fdb3dc1c857b1df7561f7807fc3667a01d9475878733258d840e` |
| flutter_lints | 6.0.0 | development | BSD-3-Clause family | `89519eca6f7b9529b35bdddd623a58c3af06a88c458dbd6531ddb4675acf75a9` |
| flutter_localizations | 0.0.0 | runtime tree | BSD-3-Clause family | `a598db94b6290ffbe10b5ecf911057b6a943351c727fdda9e5f2891d68700a20` |
| flutter_soloud | 5.3.2 | runtime tree | MIT family | `b9dc28c049f389da9771414b0c30f5369c110b81765b12affed857a68efa04e4` |
| flutter_test | 0.0.0 | development | BSD-3-Clause family | `a598db94b6290ffbe10b5ecf911057b6a943351c727fdda9e5f2891d68700a20` |
| flutter_web_plugins | 0.0.0 | runtime tree | BSD-3-Clause family | `a598db94b6290ffbe10b5ecf911057b6a943351c727fdda9e5f2891d68700a20` |
| get_it | 9.3.0 | development | MIT family | `a11025a71934291fc63ef7a67851e5fef25d04a46c9cda5dd3a10634c1ce6f4f` |
| glob | 2.2.0 | runtime tree | BSD-3-Clause family | `3c32b53167c7dae9190c38dab5dd9fe1789c53623ebc7d1babcb29914c5b3f16` |
| google_identity_services_web | 0.3.3+1 | runtime tree | BSD-3-Clause family | `89519eca6f7b9529b35bdddd623a58c3af06a88c458dbd6531ddb4675acf75a9` |
| google_sign_in | 7.2.0 | runtime tree | BSD-3-Clause family | `89519eca6f7b9529b35bdddd623a58c3af06a88c458dbd6531ddb4675acf75a9` |
| google_sign_in_android | 7.2.19 | runtime tree | BSD-3-Clause family | `420f7739f169097f0aad1242045169cd643c8f1d94e62866fad265ae4c369b7d` |
| google_sign_in_ios | 6.4.0 | runtime tree | BSD-3-Clause family | `420f7739f169097f0aad1242045169cd643c8f1d94e62866fad265ae4c369b7d` |
| google_sign_in_platform_interface | 3.1.0 | runtime tree | BSD-3-Clause family | `89519eca6f7b9529b35bdddd623a58c3af06a88c458dbd6531ddb4675acf75a9` |
| google_sign_in_web | 1.1.3 | runtime tree | BSD-3-Clause family | `420f7739f169097f0aad1242045169cd643c8f1d94e62866fad265ae4c369b7d` |
| hooks | 2.2.0 | runtime tree | BSD-3-Clause family | `21ae23b0b9ff67a2dc75ab085d1e8db8ac548c5faf370af17f28dd2ef3b52b7b` |
| http | 1.6.0 | runtime tree | BSD-3-Clause family | `3c32b53167c7dae9190c38dab5dd9fe1789c53623ebc7d1babcb29914c5b3f16` |
| http_parser | 4.1.2 | runtime tree | BSD-3-Clause family | `3c32b53167c7dae9190c38dab5dd9fe1789c53623ebc7d1babcb29914c5b3f16` |
| image | 4.13.1 | development | MIT family | `32e9713c6b00ce3b12c3e808d02acbcc2d5fea4724c6e89d82add72b005576b4` |
| in_app_review | 2.0.12 | runtime tree | MIT family | `06e7aabeead7e90a2b4eac0bf918e4820f946b6dda375c2291f66dd122872823` |
| in_app_review_platform_interface | 2.0.5 | runtime tree | MIT family | `06e7aabeead7e90a2b4eac0bf918e4820f946b6dda375c2291f66dd122872823` |
| intl | 0.20.3 | runtime tree | BSD-3-Clause family | `7e124af6a556f045cb3a20cafbdaa31602ac2c82cbcb3c3b15faaaf514b06028` |
| jni | 1.2.1 | runtime tree | BSD-3-Clause family | `08a004aa8956c3cf3b24f7f69c966247233953e18e6afaa61191ea47b7eb70f6` |
| jni_flutter | 1.1.0 | runtime tree | BSD-3-Clause family | `b1fcb475d67817411f335ac92872507011e574c4cb29cfdaaf7707b75641932c` |
| jni_util | 1.0.0 | runtime tree | BSD-3-Clause family | `b1fcb475d67817411f335ac92872507011e574c4cb29cfdaaf7707b75641932c` |
| js | 0.7.2 | runtime tree | BSD-3-Clause family | `efa4eaf6fdec22a36a61395ea70843db9ae815760bf663e068012c92b93c0184` |
| leak_tracker | 11.0.2 | development | BSD-3-Clause family | `08a004aa8956c3cf3b24f7f69c966247233953e18e6afaa61191ea47b7eb70f6` |
| leak_tracker_flutter_testing | 3.0.10 | development | BSD-3-Clause family | `08a004aa8956c3cf3b24f7f69c966247233953e18e6afaa61191ea47b7eb70f6` |
| leak_tracker_testing | 3.0.2 | development | BSD-3-Clause family | `08a004aa8956c3cf3b24f7f69c966247233953e18e6afaa61191ea47b7eb70f6` |
| lints | 6.1.0 | development | BSD-3-Clause family | `421fe78c3b5df297f8b4ab2c74f2450a274ee6d245a113091f6b9f90570af193` |
| listen | 1.0.1 | runtime tree | BSD-3-Clause family | `420f7739f169097f0aad1242045169cd643c8f1d94e62866fad265ae4c369b7d` |
| logging | 1.3.0 | runtime tree | BSD-3-Clause family | `dfb09c74e29386cd3e2719f32d4995d59526179753931d31840757c77fbf2791` |
| matcher | 0.12.20 | development | BSD-3-Clause family | `3c32b53167c7dae9190c38dab5dd9fe1789c53623ebc7d1babcb29914c5b3f16` |
| material_color_utilities | 0.13.0 | runtime tree | Apache-2.0 | `d103f246ef4c18dab8af0c1dcf6a8af884e5cff554da7261a48ac43c17d98f2e` |
| material_ui | 1.11.1 | runtime tree | BSD-3-Clause family | `420f7739f169097f0aad1242045169cd643c8f1d94e62866fad265ae4c369b7d` |
| meta | 1.19.0 | runtime tree | BSD-3-Clause family | `b71519245009a3b8f126196a5408ec031e216e8e0d985085958c6543f82a8a2a` |
| mime | 2.1.0 | runtime tree | BSD-3-Clause family | `ff15faa32a2e638107b7789592b14426162a75ba620044ee2340a20ec6ce5e73` |
| msix | 3.18.0 | development | MIT family | `950dcc25c629f14a8883db7abf87b383fcdaa3b73cec4b44d1c0535e3c016251` |
| native_toolchain_c | 0.19.6 | runtime tree | BSD-3-Clause family | `aa81abb1ac43e40d2f5a606385edd37e974a5858d4109f7f439dd43d964487a7` |
| objective_c | 9.6.4 | runtime tree | BSD-3-Clause family | `1cda25a8de6880c5338de0b4a06ee89e8537c213eb1379c16a4c035bfd198b5c` |
| package_config | 3.0.0 | runtime tree | BSD-3-Clause family | `0371d1da6a57fb791db29d29b95333429205f51f3cb2eb3a0c12d91838a38744` |
| package_info_plus | 10.2.2 | runtime tree | BSD-3-Clause family | `3b38d48befd0af70b892e13d10c9e34679416c24a9277f962629951c64d71f4c` |
| package_info_plus_platform_interface | 4.1.0 | runtime tree | BSD-3-Clause family | `3b38d48befd0af70b892e13d10c9e34679416c24a9277f962629951c64d71f4c` |
| path | 1.9.1 | runtime tree | BSD-3-Clause family | `3c32b53167c7dae9190c38dab5dd9fe1789c53623ebc7d1babcb29914c5b3f16` |
| path_provider | 2.1.6 | runtime tree | BSD-3-Clause family | `420f7739f169097f0aad1242045169cd643c8f1d94e62866fad265ae4c369b7d` |
| path_provider_android | 2.3.1 | runtime tree | BSD-3-Clause family | `420f7739f169097f0aad1242045169cd643c8f1d94e62866fad265ae4c369b7d` |
| path_provider_foundation | 2.6.0 | runtime tree | BSD-3-Clause family | `420f7739f169097f0aad1242045169cd643c8f1d94e62866fad265ae4c369b7d` |
| path_provider_linux | 2.2.2 | runtime tree | BSD-3-Clause family | `420f7739f169097f0aad1242045169cd643c8f1d94e62866fad265ae4c369b7d` |
| path_provider_platform_interface | 2.1.3 | runtime tree | BSD-3-Clause family | `420f7739f169097f0aad1242045169cd643c8f1d94e62866fad265ae4c369b7d` |
| path_provider_windows | 2.3.0 | runtime tree | BSD-3-Clause family | `89519eca6f7b9529b35bdddd623a58c3af06a88c458dbd6531ddb4675acf75a9` |
| petitparser | 7.3.0 | runtime tree | MIT family | `0be767174b97278f17da4923a74169e8645631f03ea3d8482ec3523c9b1a0dd3` |
| platform | 3.2.0 | runtime tree | BSD-3-Clause family | `143839f62c9b7f88143ea9f688361c27050888acde7696b34e04414bd254fafc` |
| plugin_platform_interface | 2.1.8 | runtime tree | BSD-3-Clause family | `89519eca6f7b9529b35bdddd623a58c3af06a88c458dbd6531ddb4675acf75a9` |
| posix | 6.5.4 | development | MIT family | `aaf6271abd048deb3125828613f1797b7556472de6c7acd7103bd43e9cb6a84b` |
| process | 5.0.6 | runtime tree | BSD-3-Clause family | `5f018bbc25a55406d7a4e1d3229135439e315210b0050ca56dbb367a4934e85d` |
| pub_semver | 2.2.1 | runtime tree | BSD-3-Clause family | `3c32b53167c7dae9190c38dab5dd9fe1789c53623ebc7d1babcb29914c5b3f16` |
| record_use | 1.1.1 | runtime tree | BSD-3-Clause family | `1cda25a8de6880c5338de0b4a06ee89e8537c213eb1379c16a4c035bfd198b5c` |
| rxdart | 0.28.0 | runtime tree | Apache-2.0 | `c71d239df91726fc519c6eb72d318ec65820627232b2f796219e87dcf35d0ab4` |
| share_plus | 13.3.0 | runtime tree | BSD-3-Clause family | `eb9741a672906ebd01fd9b3bef38f6c82eff250e91149cf404539ee7981079fd` |
| share_plus_platform_interface | 7.2.0 | runtime tree | BSD-3-Clause family | `3b38d48befd0af70b892e13d10c9e34679416c24a9277f962629951c64d71f4c` |
| shared_preferences | 2.5.6 | runtime tree | BSD-3-Clause family | `420f7739f169097f0aad1242045169cd643c8f1d94e62866fad265ae4c369b7d` |
| shared_preferences_android | 2.5.5 | runtime tree | BSD-3-Clause family | `420f7739f169097f0aad1242045169cd643c8f1d94e62866fad265ae4c369b7d` |
| shared_preferences_foundation | 2.6.2 | runtime tree | BSD-3-Clause family | `420f7739f169097f0aad1242045169cd643c8f1d94e62866fad265ae4c369b7d` |
| shared_preferences_linux | 2.4.1 | runtime tree | BSD-3-Clause family | `89519eca6f7b9529b35bdddd623a58c3af06a88c458dbd6531ddb4675acf75a9` |
| shared_preferences_platform_interface | 2.4.2 | runtime tree | BSD-3-Clause family | `420f7739f169097f0aad1242045169cd643c8f1d94e62866fad265ae4c369b7d` |
| shared_preferences_web | 2.4.3 | runtime tree | BSD-3-Clause family | `89519eca6f7b9529b35bdddd623a58c3af06a88c458dbd6531ddb4675acf75a9` |
| shared_preferences_windows | 2.4.1 | runtime tree | BSD-3-Clause family | `89519eca6f7b9529b35bdddd623a58c3af06a88c458dbd6531ddb4675acf75a9` |
| sky_engine | 0.0.0 | runtime tree | Flutter engine aggregate notices | `0d5050142d6b4605704d8844fcd5656ac23e718cf8f7d1e41149950da5edb4ef` |
| source_span | 1.10.2 | runtime tree | BSD-3-Clause family | `3c32b53167c7dae9190c38dab5dd9fe1789c53623ebc7d1babcb29914c5b3f16` |
| sqflite | 2.4.6 | runtime tree | BSD-2-Clause | `c81f9454cf3107c116bc3c1fd22b7d751523a2b11e17cf90c0db3327d3c9e0da` |
| sqflite_android | 2.4.6 | runtime tree | BSD-2-Clause | `c81f9454cf3107c116bc3c1fd22b7d751523a2b11e17cf90c0db3327d3c9e0da` |
| sqflite_common | 2.5.17 | runtime tree | BSD-2-Clause | `c81f9454cf3107c116bc3c1fd22b7d751523a2b11e17cf90c0db3327d3c9e0da` |
| sqflite_darwin | 2.4.6 | runtime tree | BSD-2-Clause | `c81f9454cf3107c116bc3c1fd22b7d751523a2b11e17cf90c0db3327d3c9e0da` |
| sqflite_platform_interface | 2.4.4 | runtime tree | BSD-2-Clause | `c81f9454cf3107c116bc3c1fd22b7d751523a2b11e17cf90c0db3327d3c9e0da` |
| stack_trace | 1.12.2 | development | BSD-3-Clause family | `ff0b91d4f3c32b25cb6ec84985e8da89b0ba2a2b2f7eef353cda5e5423a20390` |
| stream_channel | 2.1.4 | development | BSD-3-Clause family | `ff15faa32a2e638107b7789592b14426162a75ba620044ee2340a20ec6ce5e73` |
| string_scanner | 1.4.1 | runtime tree | BSD-3-Clause family | `3c32b53167c7dae9190c38dab5dd9fe1789c53623ebc7d1babcb29914c5b3f16` |
| synchronized | 3.6.1+1 | runtime tree | MIT family | `6d07c6bb60afb906049d507e19fcc4c6b59e35c0dd0f8a7302e87b3fb0576900` |
| term_glyph | 1.2.2 | runtime tree | BSD-3-Clause family | `ea97a7558a7bd7cee4e2355f7529e3cbebb0dcbb546ddb9a90f10c9eb6b08da5` |
| test_api | 0.7.14 | development | BSD-3-Clause family | `ff1b9f0df9036c04be424b1e3ce12789bea880ad5ffc3a48e069ae2d40a087a4` |
| typed_data | 1.4.0 | runtime tree | BSD-3-Clause family | `ff15faa32a2e638107b7789592b14426162a75ba620044ee2340a20ec6ce5e73` |
| url_launcher | 6.3.2 | runtime tree | BSD-3-Clause family | `89519eca6f7b9529b35bdddd623a58c3af06a88c458dbd6531ddb4675acf75a9` |
| url_launcher_android | 6.3.35 | runtime tree | BSD-3-Clause family | `420f7739f169097f0aad1242045169cd643c8f1d94e62866fad265ae4c369b7d` |
| url_launcher_ios | 6.4.2 | runtime tree | BSD-3-Clause family | `420f7739f169097f0aad1242045169cd643c8f1d94e62866fad265ae4c369b7d` |
| url_launcher_linux | 3.2.3 | runtime tree | BSD-3-Clause family | `420f7739f169097f0aad1242045169cd643c8f1d94e62866fad265ae4c369b7d` |
| url_launcher_macos | 3.2.6 | runtime tree | BSD-3-Clause family | `420f7739f169097f0aad1242045169cd643c8f1d94e62866fad265ae4c369b7d` |
| url_launcher_platform_interface | 2.3.2 | runtime tree | BSD-3-Clause family | `89519eca6f7b9529b35bdddd623a58c3af06a88c458dbd6531ddb4675acf75a9` |
| url_launcher_web | 2.4.3 | runtime tree | BSD-3-Clause family | `420f7739f169097f0aad1242045169cd643c8f1d94e62866fad265ae4c369b7d` |
| url_launcher_windows | 3.1.7 | runtime tree | BSD-3-Clause family | `420f7739f169097f0aad1242045169cd643c8f1d94e62866fad265ae4c369b7d` |
| uuid | 4.6.0 | runtime tree | MIT family | `2656b23d5495d846ed19a6073c1d45b4dab26e9af306d28a81bb3a208f827e5b` |
| vector_math | 2.4.4 | runtime tree | BSD-3-Clause family | `420f7739f169097f0aad1242045169cd643c8f1d94e62866fad265ae4c369b7d` |
| vm_service | 15.4.0 | development | BSD-3-Clause family | `ad6a71997da90924b2cfb1fb47ec46537f70faf469efe016168794ae45ed6888` |
| wakelock_plus | 1.8.2 | runtime tree | BSD-3-Clause family | `ebff92b2e4105e903605f70bac0030c20b7a1d9d43fd73f8b8aed08ab070fcb9` |
| wakelock_plus_platform_interface | 1.7.0 | runtime tree | BSD-3-Clause family | `1a95201dd1f509289fbbf929f72be2a25fd73c799697e30f5e7782a9cabf5102` |
| web | 1.1.2 | runtime tree | BSD-3-Clause family | `aa913ff50d7542eb8cc35b9f48a80928ac6819ba9057f85d424655e3e8dc271c` |
| win32 | 6.4.0 | runtime tree | BSD-3-Clause family | `87ef8bccdd619f2345ba5b9026cf1d6cccb305e36ab83849a8a3af9293abde7e` |
| windows_file_picker | 2.0.2 | runtime tree | MIT family | `12f7222de745bab3710ba88b59f33484ca423aa5e1deac9e56ed946706d5abab` |
| xdg_directories | 1.1.0 | runtime tree | BSD-3-Clause family | `89519eca6f7b9529b35bdddd623a58c3af06a88c458dbd6531ddb4675acf75a9` |
| xml | 7.2.0 | runtime tree | MIT family | `0be767174b97278f17da4923a74169e8645631f03ea3d8482ec3523c9b1a0dd3` |
| yaml | 3.1.4 | runtime tree | MIT family | `d47b93335401b052d79a2f5a3710e4cf7b5aed782faedf84d40fbdd6eb934ec7` |
