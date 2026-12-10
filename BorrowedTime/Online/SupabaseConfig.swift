import Foundation

/// Where internet rooms live. The publishable key is meant to ship inside apps: the database only
/// lets it call the room functions in `supabase/setup.sql`, never read or write tables directly.
/// Never put the database password or a secret / service_role key here.
enum SupabaseConfig {
    static let url = URL(string: "https://osooqsndqyjolozaazxl.supabase.co")!
    static let publishableKey = "sb_publishable_mq_7eC4f3D9HTmvhkGYIkA_9w14Anqt"
}
