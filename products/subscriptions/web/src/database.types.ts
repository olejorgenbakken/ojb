export type Json =
  | string
  | number
  | boolean
  | null
  | { [key: string]: Json | undefined }
  | Json[];

export type Database = {
  // Allows to automatically instantiate createClient with right options
  // instead of createClient<Database, { PostgrestVersion: 'XX' }>(URL, KEY)
  __InternalSupabase: {
    PostgrestVersion: "17.2";
  };
  public: {
    Tables: {
      accounts: {
        Row: {
          account_email: string | null;
          auth_method: string | null;
          category: string | null;
          category_id: string | null;
          created_at: string | null;
          evidence: string | null;
          first_seen: string | null;
          id: string;
          is_primary: boolean | null;
          last_seen: string | null;
          login_methods: string[] | null;
          notes: string | null;
          passkey_setup_url: string | null;
          platform: string;
          profile_id: string | null;
          profile_url: string | null;
          service: string | null;
          status: string | null;
          supports_passkeys: boolean | null;
          two_factor: boolean | null;
          updated_at: string | null;
          username: string | null;
        };
        ComputedFields: never;
        Insert: {
          account_email?: string | null;
          auth_method?: string | null;
          category?: string | null;
          category_id?: string | null;
          created_at?: string | null;
          evidence?: string | null;
          first_seen?: string | null;
          id?: string;
          is_primary?: boolean | null;
          last_seen?: string | null;
          login_methods?: string[] | null;
          notes?: string | null;
          passkey_setup_url?: string | null;
          platform: string;
          profile_id?: string | null;
          profile_url?: string | null;
          service?: string | null;
          status?: string | null;
          supports_passkeys?: boolean | null;
          two_factor?: boolean | null;
          updated_at?: string | null;
          username?: string | null;
        };
        Update: {
          account_email?: string | null;
          auth_method?: string | null;
          category?: string | null;
          category_id?: string | null;
          created_at?: string | null;
          evidence?: string | null;
          first_seen?: string | null;
          id?: string;
          is_primary?: boolean | null;
          last_seen?: string | null;
          login_methods?: string[] | null;
          notes?: string | null;
          passkey_setup_url?: string | null;
          platform?: string;
          profile_id?: string | null;
          profile_url?: string | null;
          service?: string | null;
          status?: string | null;
          supports_passkeys?: boolean | null;
          two_factor?: boolean | null;
          updated_at?: string | null;
          username?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: "accounts_category_id_fkey";
            columns: ["category_id"];
            isOneToOne: false;
            referencedRelation: "categories";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "accounts_profile_id_fkey";
            columns: ["profile_id"];
            isOneToOne: false;
            referencedRelation: "personal_profile";
            referencedColumns: ["id"];
          },
        ];
      };
      achievement_definitions: {
        Row: {
          badge_name: string | null;
          created_at: string;
          default_value: number | null;
          description: string | null;
          game_title_id: string;
          hidden: boolean | null;
          icon_gray_url: string | null;
          icon_url: string | null;
          id: string;
          name: string;
          platform: string | null;
          points: number | null;
          provider_achievement_id: string | null;
          rarity_pct: number | null;
          source: string;
          source_author: string | null;
          source_created_at: string | null;
          source_modified_at: string | null;
          true_ratio: number | null;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          badge_name?: string | null;
          created_at?: string;
          default_value?: number | null;
          description?: string | null;
          game_title_id: string;
          hidden?: boolean | null;
          icon_gray_url?: string | null;
          icon_url?: string | null;
          id?: string;
          name: string;
          platform?: string | null;
          points?: number | null;
          provider_achievement_id?: string | null;
          rarity_pct?: number | null;
          source: string;
          source_author?: string | null;
          source_created_at?: string | null;
          source_modified_at?: string | null;
          true_ratio?: number | null;
          updated_at?: string;
        };
        Update: {
          badge_name?: string | null;
          created_at?: string;
          default_value?: number | null;
          description?: string | null;
          game_title_id?: string;
          hidden?: boolean | null;
          icon_gray_url?: string | null;
          icon_url?: string | null;
          id?: string;
          name?: string;
          platform?: string | null;
          points?: number | null;
          provider_achievement_id?: string | null;
          rarity_pct?: number | null;
          source?: string;
          source_author?: string | null;
          source_created_at?: string | null;
          source_modified_at?: string | null;
          true_ratio?: number | null;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: "achievement_definitions_game_title_id_fkey";
            columns: ["game_title_id"];
            isOneToOne: false;
            referencedRelation: "game_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "achievement_definitions_game_title_id_fkey";
            columns: ["game_title_id"];
            isOneToOne: false;
            referencedRelation: "game_titles";
            referencedColumns: ["id"];
          },
        ];
      };
      achievement_profiles: {
        Row: {
          account_id: string | null;
          bronze: number | null;
          completion_pct: number | null;
          created_at: string | null;
          gamerscore: number | null;
          games_completed: number | null;
          games_played: number | null;
          gold: number | null;
          id: string;
          last_synced_at: string | null;
          notes: string | null;
          platinum: number | null;
          points: number | null;
          profile_url: string | null;
          silver: number | null;
          source: string;
          total_score: number | null;
          trophy_level: number | null;
          username: string;
        };
        ComputedFields: never;
        Insert: {
          account_id?: string | null;
          bronze?: number | null;
          completion_pct?: number | null;
          created_at?: string | null;
          gamerscore?: number | null;
          games_completed?: number | null;
          games_played?: number | null;
          gold?: number | null;
          id?: string;
          last_synced_at?: string | null;
          notes?: string | null;
          platinum?: number | null;
          points?: number | null;
          profile_url?: string | null;
          silver?: number | null;
          source: string;
          total_score?: number | null;
          trophy_level?: number | null;
          username: string;
        };
        Update: {
          account_id?: string | null;
          bronze?: number | null;
          completion_pct?: number | null;
          created_at?: string | null;
          gamerscore?: number | null;
          games_completed?: number | null;
          games_played?: number | null;
          gold?: number | null;
          id?: string;
          last_synced_at?: string | null;
          notes?: string | null;
          platinum?: number | null;
          points?: number | null;
          profile_url?: string | null;
          silver?: number | null;
          source?: string;
          total_score?: number | null;
          trophy_level?: number | null;
          username?: string;
        };
        Relationships: [
          {
            foreignKeyName: "achievement_profiles_account_id_fkey";
            columns: ["account_id"];
            isOneToOne: false;
            referencedRelation: "accounts";
            referencedColumns: ["id"];
          },
        ];
      };
      achievement_unlocks: {
        Row: {
          achievement_definition_id: string | null;
          achievement_name: string;
          achievement_profile_id: string;
          created_at: string | null;
          description: string | null;
          game_name: string;
          game_title_id: string | null;
          id: string;
          platform: string | null;
          points: number | null;
          rarity_pct: number | null;
          source: string;
          unlocked_at: string | null;
          username: string;
        };
        ComputedFields: never;
        Insert: {
          achievement_definition_id?: string | null;
          achievement_name: string;
          achievement_profile_id: string;
          created_at?: string | null;
          description?: string | null;
          game_name: string;
          game_title_id?: string | null;
          id?: string;
          platform?: string | null;
          points?: number | null;
          rarity_pct?: number | null;
          source: string;
          unlocked_at?: string | null;
          username: string;
        };
        Update: {
          achievement_definition_id?: string | null;
          achievement_name?: string;
          achievement_profile_id?: string;
          created_at?: string | null;
          description?: string | null;
          game_name?: string;
          game_title_id?: string | null;
          id?: string;
          platform?: string | null;
          points?: number | null;
          rarity_pct?: number | null;
          source?: string;
          unlocked_at?: string | null;
          username?: string;
        };
        Relationships: [
          {
            foreignKeyName: "achievement_unlocks_achievement_profile_id_fkey";
            columns: ["achievement_profile_id"];
            isOneToOne: false;
            referencedRelation: "achievement_profiles";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "achievement_unlocks_achievement_profile_id_fkey";
            columns: ["achievement_profile_id"];
            isOneToOne: false;
            referencedRelation: "profile_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "achievement_unlocks_definition_id_fkey";
            columns: ["achievement_definition_id"];
            isOneToOne: false;
            referencedRelation: "achievement_definitions";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "achievement_unlocks_game_title_id_fkey";
            columns: ["game_title_id"];
            isOneToOne: false;
            referencedRelation: "game_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "achievement_unlocks_game_title_id_fkey";
            columns: ["game_title_id"];
            isOneToOne: false;
            referencedRelation: "game_titles";
            referencedColumns: ["id"];
          },
        ];
      };
      albums: {
        Row: {
          apple_artist_id: string | null;
          apple_collection_id: string | null;
          artist_id: string | null;
          category_id: string | null;
          confidence: number | null;
          confidence_apple: number | null;
          confidence_deezer: number | null;
          cover_source: string | null;
          cover_url: string | null;
          created_at: string;
          deezer_artist: string | null;
          deezer_id: number | null;
          deezer_title: string | null;
          explicit: boolean | null;
          explicit_source: string | null;
          genre: string | null;
          genre_source: string | null;
          id: string;
          image_url: string | null;
          label: string | null;
          lb_listen_count: number | null;
          match_status: string | null;
          notes: string | null;
          record_type: string | null;
          release_date: string | null;
          release_date_source: string | null;
          release_year: number | null;
          sources_used: string | null;
          spotify_id: string | null;
          statsfm_streams: number | null;
          title: string;
          total_tracks: number | null;
          total_tracks_source: string | null;
          upc: number | null;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          apple_artist_id?: string | null;
          apple_collection_id?: string | null;
          artist_id?: string | null;
          category_id?: string | null;
          confidence?: number | null;
          confidence_apple?: number | null;
          confidence_deezer?: number | null;
          cover_source?: string | null;
          cover_url?: string | null;
          created_at?: string;
          deezer_artist?: string | null;
          deezer_id?: number | null;
          deezer_title?: string | null;
          explicit?: boolean | null;
          explicit_source?: string | null;
          genre?: string | null;
          genre_source?: string | null;
          id?: string;
          image_url?: string | null;
          label?: string | null;
          lb_listen_count?: number | null;
          match_status?: string | null;
          notes?: string | null;
          record_type?: string | null;
          release_date?: string | null;
          release_date_source?: string | null;
          release_year?: number | null;
          sources_used?: string | null;
          spotify_id?: string | null;
          statsfm_streams?: number | null;
          title: string;
          total_tracks?: number | null;
          total_tracks_source?: string | null;
          upc?: number | null;
          updated_at?: string;
        };
        Update: {
          apple_artist_id?: string | null;
          apple_collection_id?: string | null;
          artist_id?: string | null;
          category_id?: string | null;
          confidence?: number | null;
          confidence_apple?: number | null;
          confidence_deezer?: number | null;
          cover_source?: string | null;
          cover_url?: string | null;
          created_at?: string;
          deezer_artist?: string | null;
          deezer_id?: number | null;
          deezer_title?: string | null;
          explicit?: boolean | null;
          explicit_source?: string | null;
          genre?: string | null;
          genre_source?: string | null;
          id?: string;
          image_url?: string | null;
          label?: string | null;
          lb_listen_count?: number | null;
          match_status?: string | null;
          notes?: string | null;
          record_type?: string | null;
          release_date?: string | null;
          release_date_source?: string | null;
          release_year?: number | null;
          sources_used?: string | null;
          spotify_id?: string | null;
          statsfm_streams?: number | null;
          title?: string;
          total_tracks?: number | null;
          total_tracks_source?: string | null;
          upc?: number | null;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: "albums_artist_id_fkey";
            columns: ["artist_id"];
            isOneToOne: false;
            referencedRelation: "artist_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "albums_artist_id_fkey";
            columns: ["artist_id"];
            isOneToOne: false;
            referencedRelation: "artists";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "albums_category_id_fkey";
            columns: ["category_id"];
            isOneToOne: false;
            referencedRelation: "categories";
            referencedColumns: ["id"];
          },
        ];
      };
      app_purchases: {
        Row: {
          account: string | null;
          account_id: string | null;
          app_name: string;
          category: string | null;
          created_at: string | null;
          currency: string | null;
          developer: string | null;
          id: string;
          is_subscription: boolean | null;
          notes: string | null;
          order_id: string | null;
          price: number | null;
          purchase_date: string | null;
          purchase_type: string | null;
          renewal_date: string | null;
          source_date: string | null;
          source_subject: string | null;
          store: string;
          subscription_status: string | null;
          updated_at: string | null;
        };
        ComputedFields: never;
        Insert: {
          account?: string | null;
          account_id?: string | null;
          app_name: string;
          category?: string | null;
          created_at?: string | null;
          currency?: string | null;
          developer?: string | null;
          id?: string;
          is_subscription?: boolean | null;
          notes?: string | null;
          order_id?: string | null;
          price?: number | null;
          purchase_date?: string | null;
          purchase_type?: string | null;
          renewal_date?: string | null;
          source_date?: string | null;
          source_subject?: string | null;
          store: string;
          subscription_status?: string | null;
          updated_at?: string | null;
        };
        Update: {
          account?: string | null;
          account_id?: string | null;
          app_name?: string;
          category?: string | null;
          created_at?: string | null;
          currency?: string | null;
          developer?: string | null;
          id?: string;
          is_subscription?: boolean | null;
          notes?: string | null;
          order_id?: string | null;
          price?: number | null;
          purchase_date?: string | null;
          purchase_type?: string | null;
          renewal_date?: string | null;
          source_date?: string | null;
          source_subject?: string | null;
          store?: string;
          subscription_status?: string | null;
          updated_at?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: "app_purchases_account_id_fkey";
            columns: ["account_id"];
            isOneToOne: false;
            referencedRelation: "accounts";
            referencedColumns: ["id"];
          },
        ];
      };
      apps: {
        Row: {
          category: string | null;
          category_id: string | null;
          currency: string | null;
          id: string;
          image_url: string | null;
          name: string | null;
          notes: string | null;
          platform: string | null;
          platform_id: string | null;
          price: number | null;
          purchase_date: string | null;
          retailer: string | null;
          retailer_id: string | null;
          source_date: string | null;
          source_subject: string | null;
          status: string | null;
        };
        ComputedFields: never;
        Insert: {
          category?: string | null;
          category_id?: string | null;
          currency?: string | null;
          id: string;
          image_url?: string | null;
          name?: string | null;
          notes?: string | null;
          platform?: string | null;
          platform_id?: string | null;
          price?: number | null;
          purchase_date?: string | null;
          retailer?: string | null;
          retailer_id?: string | null;
          source_date?: string | null;
          source_subject?: string | null;
          status?: string | null;
        };
        Update: {
          category?: string | null;
          category_id?: string | null;
          currency?: string | null;
          id?: string;
          image_url?: string | null;
          name?: string | null;
          notes?: string | null;
          platform?: string | null;
          platform_id?: string | null;
          price?: number | null;
          purchase_date?: string | null;
          retailer?: string | null;
          retailer_id?: string | null;
          source_date?: string | null;
          source_subject?: string | null;
          status?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: "apps_category_id_fkey";
            columns: ["category_id"];
            isOneToOne: false;
            referencedRelation: "categories";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "apps_platform_id_fkey";
            columns: ["platform_id"];
            isOneToOne: false;
            referencedRelation: "platforms";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "apps_retailer_id_fkey";
            columns: ["retailer_id"];
            isOneToOne: false;
            referencedRelation: "retailers";
            referencedColumns: ["id"];
          },
        ];
      };
      artist_rankings: {
        Row: {
          artist_id: string;
          period: string;
          play_count: number;
          position: number;
        };
        ComputedFields: never;
        Insert: {
          artist_id: string;
          period: string;
          play_count: number;
          position: number;
        };
        Update: {
          artist_id?: string;
          period?: string;
          play_count?: number;
          position?: number;
        };
        Relationships: [
          {
            foreignKeyName: "artist_rankings_artist_id_fkey";
            columns: ["artist_id"];
            isOneToOne: false;
            referencedRelation: "artist_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "artist_rankings_artist_id_fkey";
            columns: ["artist_id"];
            isOneToOne: false;
            referencedRelation: "artists";
            referencedColumns: ["id"];
          },
        ];
      };
      artists: {
        Row: {
          apple_artist_id: number | null;
          apple_id: string | null;
          category_id: string | null;
          confidence: number | null;
          confidence_apple: number | null;
          confidence_deezer: number | null;
          created_at: string;
          deezer_fans: number | null;
          deezer_id: number | null;
          deezer_name: string | null;
          deezer_nb_album: number | null;
          genre_source: string | null;
          genres: string[];
          id: string;
          image_url: string | null;
          lastfm_url: string | null;
          lb_listen_count: number | null;
          match_status: string | null;
          mbid_enriched: string | null;
          mbid_match_name: string | null;
          mbid_source: string | null;
          name: string;
          notes: string | null;
          picture_url: string | null;
          primary_genre: string | null;
          sources_used: string | null;
          spotify_id: string | null;
          statsfm_streams: number | null;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          apple_artist_id?: number | null;
          apple_id?: string | null;
          category_id?: string | null;
          confidence?: number | null;
          confidence_apple?: number | null;
          confidence_deezer?: number | null;
          created_at?: string;
          deezer_fans?: number | null;
          deezer_id?: number | null;
          deezer_name?: string | null;
          deezer_nb_album?: number | null;
          genre_source?: string | null;
          genres?: string[];
          id?: string;
          image_url?: string | null;
          lastfm_url?: string | null;
          lb_listen_count?: number | null;
          match_status?: string | null;
          mbid_enriched?: string | null;
          mbid_match_name?: string | null;
          mbid_source?: string | null;
          name: string;
          notes?: string | null;
          picture_url?: string | null;
          primary_genre?: string | null;
          sources_used?: string | null;
          spotify_id?: string | null;
          statsfm_streams?: number | null;
          updated_at?: string;
        };
        Update: {
          apple_artist_id?: number | null;
          apple_id?: string | null;
          category_id?: string | null;
          confidence?: number | null;
          confidence_apple?: number | null;
          confidence_deezer?: number | null;
          created_at?: string;
          deezer_fans?: number | null;
          deezer_id?: number | null;
          deezer_name?: string | null;
          deezer_nb_album?: number | null;
          genre_source?: string | null;
          genres?: string[];
          id?: string;
          image_url?: string | null;
          lastfm_url?: string | null;
          lb_listen_count?: number | null;
          match_status?: string | null;
          mbid_enriched?: string | null;
          mbid_match_name?: string | null;
          mbid_source?: string | null;
          name?: string;
          notes?: string | null;
          picture_url?: string | null;
          primary_genre?: string | null;
          sources_used?: string | null;
          spotify_id?: string | null;
          statsfm_streams?: number | null;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: "artists_category_id_fkey";
            columns: ["category_id"];
            isOneToOne: false;
            referencedRelation: "categories";
            referencedColumns: ["id"];
          },
        ];
      };
      books: {
        Row: {
          account_id: string | null;
          author: string | null;
          average_rating: number | null;
          category_id: string | null;
          cover_url: string | null;
          created_at: string;
          currency: string;
          description: string | null;
          edition_confidence: string | null;
          edition_count: number | null;
          first_publish_year: number | null;
          format: string | null;
          genre: string | null;
          goodreads_account: string | null;
          goodreads_book_id: string | null;
          goodreads_review_id: string | null;
          google_books_info_url: string | null;
          google_books_preview_url: string | null;
          google_books_volume_id: string | null;
          hardcover_account: string | null;
          hardcover_read_count: number | null;
          id: string;
          image_url: string | null;
          import_source: string | null;
          isbn: string | null;
          isbn10: number | null;
          isbn13: number | null;
          language: string | null;
          local_source_name: string | null;
          location_id: string | null;
          notes: string | null;
          open_library_source_url: string | null;
          open_library_synced_at: string | null;
          openlibrary_edition_key: string | null;
          openlibrary_work_key: string | null;
          order_id: string | null;
          order_ref: string | null;
          other_english_editions: string | null;
          pages: number | null;
          price: number | null;
          publication_year: number | null;
          published_year: number | null;
          publisher: string | null;
          purchase_currency: string | null;
          purchase_date: string | null;
          purchase_price: number | null;
          purchase_retailer: string | null;
          rating: number | null;
          ratings_count: number | null;
          reading_status: string | null;
          retailer: string | null;
          retailer_id: string | null;
          source: string | null;
          source_urls: string | null;
          status: string;
          subjects: string | null;
          subtitle: string | null;
          title: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          account_id?: string | null;
          author?: string | null;
          average_rating?: number | null;
          category_id?: string | null;
          cover_url?: string | null;
          created_at?: string;
          currency?: string;
          description?: string | null;
          edition_confidence?: string | null;
          edition_count?: number | null;
          first_publish_year?: number | null;
          format?: string | null;
          genre?: string | null;
          goodreads_account?: string | null;
          goodreads_book_id?: string | null;
          goodreads_review_id?: string | null;
          google_books_info_url?: string | null;
          google_books_preview_url?: string | null;
          google_books_volume_id?: string | null;
          hardcover_account?: string | null;
          hardcover_read_count?: number | null;
          id?: string;
          image_url?: string | null;
          import_source?: string | null;
          isbn?: string | null;
          isbn10?: number | null;
          isbn13?: number | null;
          language?: string | null;
          local_source_name?: string | null;
          location_id?: string | null;
          notes?: string | null;
          open_library_source_url?: string | null;
          open_library_synced_at?: string | null;
          openlibrary_edition_key?: string | null;
          openlibrary_work_key?: string | null;
          order_id?: string | null;
          order_ref?: string | null;
          other_english_editions?: string | null;
          pages?: number | null;
          price?: number | null;
          publication_year?: number | null;
          published_year?: number | null;
          publisher?: string | null;
          purchase_currency?: string | null;
          purchase_date?: string | null;
          purchase_price?: number | null;
          purchase_retailer?: string | null;
          rating?: number | null;
          ratings_count?: number | null;
          reading_status?: string | null;
          retailer?: string | null;
          retailer_id?: string | null;
          source?: string | null;
          source_urls?: string | null;
          status?: string;
          subjects?: string | null;
          subtitle?: string | null;
          title: string;
          updated_at?: string;
        };
        Update: {
          account_id?: string | null;
          author?: string | null;
          average_rating?: number | null;
          category_id?: string | null;
          cover_url?: string | null;
          created_at?: string;
          currency?: string;
          description?: string | null;
          edition_confidence?: string | null;
          edition_count?: number | null;
          first_publish_year?: number | null;
          format?: string | null;
          genre?: string | null;
          goodreads_account?: string | null;
          goodreads_book_id?: string | null;
          goodreads_review_id?: string | null;
          google_books_info_url?: string | null;
          google_books_preview_url?: string | null;
          google_books_volume_id?: string | null;
          hardcover_account?: string | null;
          hardcover_read_count?: number | null;
          id?: string;
          image_url?: string | null;
          import_source?: string | null;
          isbn?: string | null;
          isbn10?: number | null;
          isbn13?: number | null;
          language?: string | null;
          local_source_name?: string | null;
          location_id?: string | null;
          notes?: string | null;
          open_library_source_url?: string | null;
          open_library_synced_at?: string | null;
          openlibrary_edition_key?: string | null;
          openlibrary_work_key?: string | null;
          order_id?: string | null;
          order_ref?: string | null;
          other_english_editions?: string | null;
          pages?: number | null;
          price?: number | null;
          publication_year?: number | null;
          published_year?: number | null;
          publisher?: string | null;
          purchase_currency?: string | null;
          purchase_date?: string | null;
          purchase_price?: number | null;
          purchase_retailer?: string | null;
          rating?: number | null;
          ratings_count?: number | null;
          reading_status?: string | null;
          retailer?: string | null;
          retailer_id?: string | null;
          source?: string | null;
          source_urls?: string | null;
          status?: string;
          subjects?: string | null;
          subtitle?: string | null;
          title?: string;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: "books_account_id_fkey";
            columns: ["account_id"];
            isOneToOne: false;
            referencedRelation: "accounts";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "books_category_id_fkey";
            columns: ["category_id"];
            isOneToOne: false;
            referencedRelation: "categories";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "books_location_id_fkey";
            columns: ["location_id"];
            isOneToOne: false;
            referencedRelation: "locations";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "books_order_id_fkey";
            columns: ["order_id"];
            isOneToOne: false;
            referencedRelation: "orders";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "books_retailer_id_fkey";
            columns: ["retailer_id"];
            isOneToOne: false;
            referencedRelation: "retailers";
            referencedColumns: ["id"];
          },
        ];
      };
      brands: {
        Row: {
          id: string;
          name: string;
        };
        ComputedFields: never;
        Insert: {
          id?: string;
          name: string;
        };
        Update: {
          id?: string;
          name?: string;
        };
        Relationships: [];
      };
      categories: {
        Row: {
          id: string;
          name: string;
          scope: string | null;
        };
        ComputedFields: never;
        Insert: {
          id?: string;
          name: string;
          scope?: string | null;
        };
        Update: {
          id?: string;
          name?: string;
          scope?: string | null;
        };
        Relationships: [];
      };
      clothing_items: {
        Row: {
          brand: string | null;
          brand_id: string | null;
          colour: string | null;
          condition: string | null;
          confidence: string | null;
          created_at: string | null;
          currency: string | null;
          external_id: string | null;
          fit: string | null;
          id: string;
          image_url: string | null;
          is_favourite: boolean | null;
          last_used_at: string | null;
          location: string | null;
          location_id: string | null;
          material: string | null;
          name: string;
          notes: string | null;
          order_id: string | null;
          order_ref: string | null;
          price: number | null;
          price_known: boolean | null;
          product_url: string | null;
          purchase_date: string | null;
          quantity: number | null;
          retailer: string | null;
          retailer_id: string | null;
          season: string | null;
          size: string | null;
          source_date: string | null;
          source_subject: string | null;
          status: string | null;
          subcategory: string;
          tags: string[] | null;
          times_worn: number | null;
          updated_at: string | null;
          wear_count_source: string | null;
        };
        ComputedFields: never;
        Insert: {
          brand?: string | null;
          brand_id?: string | null;
          colour?: string | null;
          condition?: string | null;
          confidence?: string | null;
          created_at?: string | null;
          currency?: string | null;
          external_id?: string | null;
          fit?: string | null;
          id: string;
          image_url?: string | null;
          is_favourite?: boolean | null;
          last_used_at?: string | null;
          location?: string | null;
          location_id?: string | null;
          material?: string | null;
          name: string;
          notes?: string | null;
          order_id?: string | null;
          order_ref?: string | null;
          price?: number | null;
          price_known?: boolean | null;
          product_url?: string | null;
          purchase_date?: string | null;
          quantity?: number | null;
          retailer?: string | null;
          retailer_id?: string | null;
          season?: string | null;
          size?: string | null;
          source_date?: string | null;
          source_subject?: string | null;
          status?: string | null;
          subcategory: string;
          tags?: string[] | null;
          times_worn?: number | null;
          updated_at?: string | null;
          wear_count_source?: string | null;
        };
        Update: {
          brand?: string | null;
          brand_id?: string | null;
          colour?: string | null;
          condition?: string | null;
          confidence?: string | null;
          created_at?: string | null;
          currency?: string | null;
          external_id?: string | null;
          fit?: string | null;
          id?: string;
          image_url?: string | null;
          is_favourite?: boolean | null;
          last_used_at?: string | null;
          location?: string | null;
          location_id?: string | null;
          material?: string | null;
          name?: string;
          notes?: string | null;
          order_id?: string | null;
          order_ref?: string | null;
          price?: number | null;
          price_known?: boolean | null;
          product_url?: string | null;
          purchase_date?: string | null;
          quantity?: number | null;
          retailer?: string | null;
          retailer_id?: string | null;
          season?: string | null;
          size?: string | null;
          source_date?: string | null;
          source_subject?: string | null;
          status?: string | null;
          subcategory?: string;
          tags?: string[] | null;
          times_worn?: number | null;
          updated_at?: string | null;
          wear_count_source?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: "clothing_items_brand_id_fkey";
            columns: ["brand_id"];
            isOneToOne: false;
            referencedRelation: "brands";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "clothing_items_location_id_fkey";
            columns: ["location_id"];
            isOneToOne: false;
            referencedRelation: "locations";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "clothing_items_order_ref_fkey";
            columns: ["order_ref"];
            isOneToOne: false;
            referencedRelation: "orders";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "clothing_items_retailer_id_fkey";
            columns: ["retailer_id"];
            isOneToOne: false;
            referencedRelation: "retailers";
            referencedColumns: ["id"];
          },
        ];
      };
      companies: {
        Row: {
          id: string;
          name: string;
        };
        ComputedFields: never;
        Insert: {
          id?: string;
          name: string;
        };
        Update: {
          id?: string;
          name?: string;
        };
        Relationships: [];
      };
      competition_entries: {
        Row: {
          competition_id: string;
          confirmed: boolean;
          created_at: string;
          door_number: number | null;
          entered_by: string;
          entry_count: number;
          entry_date: string;
          entry_details: string | null;
          entry_method: string | null;
          id: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          competition_id: string;
          confirmed?: boolean;
          created_at?: string;
          door_number?: number | null;
          entered_by?: string;
          entry_count?: number;
          entry_date?: string;
          entry_details?: string | null;
          entry_method?: string | null;
          id?: string;
          updated_at?: string;
        };
        Update: {
          competition_id?: string;
          confirmed?: boolean;
          created_at?: string;
          door_number?: number | null;
          entered_by?: string;
          entry_count?: number;
          entry_date?: string;
          entry_details?: string | null;
          entry_method?: string | null;
          id?: string;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: "competition_entries_competition_id_fkey";
            columns: ["competition_id"];
            isOneToOne: false;
            referencedRelation: "competitions";
            referencedColumns: ["id"];
          },
        ];
      };
      competition_wins: {
        Row: {
          claim_deadline: string | null;
          competition_id: string | null;
          created_at: string;
          email_from: string | null;
          email_subject: string | null;
          id: string;
          notes: string | null;
          notified_at: string | null;
          organizer: string;
          prize: string;
          status: string;
          title: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          claim_deadline?: string | null;
          competition_id?: string | null;
          created_at?: string;
          email_from?: string | null;
          email_subject?: string | null;
          id?: string;
          notes?: string | null;
          notified_at?: string | null;
          organizer: string;
          prize: string;
          status?: string;
          title: string;
          updated_at?: string;
        };
        Update: {
          claim_deadline?: string | null;
          competition_id?: string | null;
          created_at?: string;
          email_from?: string | null;
          email_subject?: string | null;
          id?: string;
          notes?: string | null;
          notified_at?: string | null;
          organizer?: string;
          prize?: string;
          status?: string;
          title?: string;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: "competition_wins_competition_id_fkey";
            columns: ["competition_id"];
            isOneToOne: false;
            referencedRelation: "competitions";
            referencedColumns: ["id"];
          },
        ];
      };
      competitions: {
        Row: {
          category: string | null;
          closes_at: string | null;
          created_at: string;
          draw_date: string | null;
          id: string;
          is_daily: boolean;
          name: string;
          notes: string | null;
          organizer: string;
          platform: string | null;
          prize: string | null;
          requires_public_action: boolean;
          status: string;
          terms_notes: string | null;
          updated_at: string;
          url: string | null;
        };
        ComputedFields: never;
        Insert: {
          category?: string | null;
          closes_at?: string | null;
          created_at?: string;
          draw_date?: string | null;
          id?: string;
          is_daily?: boolean;
          name: string;
          notes?: string | null;
          organizer: string;
          platform?: string | null;
          prize?: string | null;
          requires_public_action?: boolean;
          status?: string;
          terms_notes?: string | null;
          updated_at?: string;
          url?: string | null;
        };
        Update: {
          category?: string | null;
          closes_at?: string | null;
          created_at?: string;
          draw_date?: string | null;
          id?: string;
          is_daily?: boolean;
          name?: string;
          notes?: string | null;
          organizer?: string;
          platform?: string | null;
          prize?: string | null;
          requires_public_action?: boolean;
          status?: string;
          terms_notes?: string | null;
          updated_at?: string;
          url?: string | null;
        };
        Relationships: [];
      };
      contact_addresses: {
        Row: {
          address_line1: string;
          address_line2: string | null;
          city: string;
          contact_id: string;
          country_code: string;
          created_at: string;
          id: string;
          is_primary: boolean;
          label: string;
          postal_code: string | null;
          region: string | null;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          address_line1: string;
          address_line2?: string | null;
          city: string;
          contact_id: string;
          country_code: string;
          created_at?: string;
          id?: string;
          is_primary?: boolean;
          label?: string;
          postal_code?: string | null;
          region?: string | null;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          address_line1?: string;
          address_line2?: string | null;
          city?: string;
          contact_id?: string;
          country_code?: string;
          created_at?: string;
          id?: string;
          is_primary?: boolean;
          label?: string;
          postal_code?: string | null;
          region?: string | null;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: "contact_addresses_contact_id_user_id_fkey";
            columns: ["contact_id", "user_id"];
            isOneToOne: false;
            referencedRelation: "contacts";
            referencedColumns: ["id", "user_id"];
          },
        ];
      };
      contact_aliases: {
        Row: {
          alias: string;
          contact_id: string;
          created_at: string;
          id: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          alias: string;
          contact_id: string;
          created_at?: string;
          id?: string;
          user_id: string;
        };
        Update: {
          alias?: string;
          contact_id?: string;
          created_at?: string;
          id?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: "contact_aliases_contact_id_user_id_fkey";
            columns: ["contact_id", "user_id"];
            isOneToOne: false;
            referencedRelation: "contacts";
            referencedColumns: ["id", "user_id"];
          },
        ];
      };
      contact_date_types: {
        Row: {
          id: string;
          label: string;
        };
        ComputedFields: never;
        Insert: {
          id: string;
          label: string;
        };
        Update: {
          id?: string;
          label?: string;
        };
        Relationships: [];
      };
      contact_dates: {
        Row: {
          contact_id: string;
          created_at: string;
          date_type_id: string;
          day: number;
          id: string;
          month: number;
          updated_at: string;
          user_id: string;
          year: number | null;
        };
        ComputedFields: never;
        Insert: {
          contact_id: string;
          created_at?: string;
          date_type_id: string;
          day: number;
          id?: string;
          month: number;
          updated_at?: string;
          user_id: string;
          year?: number | null;
        };
        Update: {
          contact_id?: string;
          created_at?: string;
          date_type_id?: string;
          day?: number;
          id?: string;
          month?: number;
          updated_at?: string;
          user_id?: string;
          year?: number | null;
        };
        Relationships: [
          {
            foreignKeyName: "contact_dates_contact_id_user_id_fkey";
            columns: ["contact_id", "user_id"];
            isOneToOne: false;
            referencedRelation: "contacts";
            referencedColumns: ["id", "user_id"];
          },
          {
            foreignKeyName: "contact_dates_date_type_id_fkey";
            columns: ["date_type_id"];
            isOneToOne: false;
            referencedRelation: "contact_date_types";
            referencedColumns: ["id"];
          },
        ];
      };
      contact_emails: {
        Row: {
          contact_id: string;
          created_at: string;
          email: string;
          id: string;
          is_primary: boolean;
          label: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          contact_id: string;
          created_at?: string;
          email: string;
          id?: string;
          is_primary?: boolean;
          label?: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          contact_id?: string;
          created_at?: string;
          email?: string;
          id?: string;
          is_primary?: boolean;
          label?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: "contact_emails_contact_id_user_id_fkey";
            columns: ["contact_id", "user_id"];
            isOneToOne: false;
            referencedRelation: "contacts";
            referencedColumns: ["id", "user_id"];
          },
        ];
      };
      contact_employments: {
        Row: {
          company_id: string;
          confidence: number | null;
          contact_id: string;
          created_at: string;
          employment_type: string | null;
          end_date: string | null;
          id: string;
          is_primary: boolean;
          job_title: string | null;
          source: string;
          start_date: string | null;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          company_id: string;
          confidence?: number | null;
          contact_id: string;
          created_at?: string;
          employment_type?: string | null;
          end_date?: string | null;
          id?: string;
          is_primary?: boolean;
          job_title?: string | null;
          source?: string;
          start_date?: string | null;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          company_id?: string;
          confidence?: number | null;
          contact_id?: string;
          created_at?: string;
          employment_type?: string | null;
          end_date?: string | null;
          id?: string;
          is_primary?: boolean;
          job_title?: string | null;
          source?: string;
          start_date?: string | null;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: "contact_employments_company_id_fkey";
            columns: ["company_id"];
            isOneToOne: false;
            referencedRelation: "companies";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "contact_employments_company_id_fkey";
            columns: ["company_id"];
            isOneToOne: false;
            referencedRelation: "company_games";
            referencedColumns: ["record_id"];
          },
          {
            foreignKeyName: "contact_employments_company_id_fkey";
            columns: ["company_id"];
            isOneToOne: false;
            referencedRelation: "company_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "contact_employments_contact_owner_fkey";
            columns: ["contact_id", "user_id"];
            isOneToOne: false;
            referencedRelation: "contacts";
            referencedColumns: ["id", "user_id"];
          },
        ];
      };
      contact_phone_numbers: {
        Row: {
          contact_id: string;
          created_at: string;
          id: string;
          is_primary: boolean;
          label: string;
          phone_number: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          contact_id: string;
          created_at?: string;
          id?: string;
          is_primary?: boolean;
          label?: string;
          phone_number: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          contact_id?: string;
          created_at?: string;
          id?: string;
          is_primary?: boolean;
          label?: string;
          phone_number?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: "contact_phone_numbers_contact_id_user_id_fkey";
            columns: ["contact_id", "user_id"];
            isOneToOne: false;
            referencedRelation: "contacts";
            referencedColumns: ["id", "user_id"];
          },
        ];
      };
      contact_profile_relationships: {
        Row: {
          contact_id: string;
          created_at: string;
          id: string;
          relationship_type_id: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          contact_id: string;
          created_at?: string;
          id?: string;
          relationship_type_id: string;
          user_id: string;
        };
        Update: {
          contact_id?: string;
          created_at?: string;
          id?: string;
          relationship_type_id?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: "contact_profile_relationships_contact_id_user_id_fkey";
            columns: ["contact_id", "user_id"];
            isOneToOne: false;
            referencedRelation: "contacts";
            referencedColumns: ["id", "user_id"];
          },
          {
            foreignKeyName: "contact_profile_relationships_relationship_type_id_fkey";
            columns: ["relationship_type_id"];
            isOneToOne: false;
            referencedRelation: "relationship_types";
            referencedColumns: ["id"];
          },
        ];
      };
      contact_relationships: {
        Row: {
          canonical_type_id: string | null;
          confidence: number | null;
          contact_id: string;
          created_at: string;
          id: string;
          pair_high: string | null;
          pair_low: string | null;
          related_contact_id: string;
          relationship_type_id: string;
          source: string | null;
          user_id: string;
          valid_from: string | null;
          valid_to: string | null;
        };
        ComputedFields: never;
        Insert: {
          canonical_type_id?: string | null;
          confidence?: number | null;
          contact_id: string;
          created_at?: string;
          id?: string;
          pair_high?: string | null;
          pair_low?: string | null;
          related_contact_id: string;
          relationship_type_id: string;
          source?: string | null;
          user_id: string;
          valid_from?: string | null;
          valid_to?: string | null;
        };
        Update: {
          canonical_type_id?: string | null;
          confidence?: number | null;
          contact_id?: string;
          created_at?: string;
          id?: string;
          pair_high?: string | null;
          pair_low?: string | null;
          related_contact_id?: string;
          relationship_type_id?: string;
          source?: string | null;
          user_id?: string;
          valid_from?: string | null;
          valid_to?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: "contact_relationships_canonical_type_id_fkey";
            columns: ["canonical_type_id"];
            isOneToOne: false;
            referencedRelation: "relationship_types";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "contact_relationships_contact_id_user_id_fkey";
            columns: ["contact_id", "user_id"];
            isOneToOne: false;
            referencedRelation: "contacts";
            referencedColumns: ["id", "user_id"];
          },
          {
            foreignKeyName: "contact_relationships_pair_high_fkey";
            columns: ["pair_high"];
            isOneToOne: false;
            referencedRelation: "contacts";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "contact_relationships_pair_low_fkey";
            columns: ["pair_low"];
            isOneToOne: false;
            referencedRelation: "contacts";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "contact_relationships_related_contact_id_user_id_fkey";
            columns: ["related_contact_id", "user_id"];
            isOneToOne: false;
            referencedRelation: "contacts";
            referencedColumns: ["id", "user_id"];
          },
          {
            foreignKeyName: "contact_relationships_relationship_type_id_fkey";
            columns: ["relationship_type_id"];
            isOneToOne: false;
            referencedRelation: "relationship_types";
            referencedColumns: ["id"];
          },
        ];
      };
      contact_social_profiles: {
        Row: {
          contact_id: string;
          created_at: string;
          id: string;
          platform: string;
          updated_at: string;
          url: string;
          user_id: string;
          username: string | null;
        };
        ComputedFields: never;
        Insert: {
          contact_id: string;
          created_at?: string;
          id?: string;
          platform: string;
          updated_at?: string;
          url: string;
          user_id: string;
          username?: string | null;
        };
        Update: {
          contact_id?: string;
          created_at?: string;
          id?: string;
          platform?: string;
          updated_at?: string;
          url?: string;
          user_id?: string;
          username?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: "contact_social_profiles_contact_id_user_id_fkey";
            columns: ["contact_id", "user_id"];
            isOneToOne: false;
            referencedRelation: "contacts";
            referencedColumns: ["id", "user_id"];
          },
        ];
      };
      contacts: {
        Row: {
          archived_at: string | null;
          created_at: string;
          employer: string | null;
          family_name: string | null;
          full_name: string | null;
          gender: string | null;
          given_name: string;
          id: string;
          labels: string[];
          middle_name: string | null;
          nickname: string | null;
          notes: string | null;
          occupation: string | null;
          personal_website: string | null;
          photo_path: string | null;
          preferred_pronouns: string | null;
          status: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          archived_at?: string | null;
          created_at?: string;
          employer?: string | null;
          family_name?: string | null;
          full_name?: never;
          gender?: string | null;
          given_name: string;
          id?: string;
          labels?: string[];
          middle_name?: string | null;
          nickname?: string | null;
          notes?: string | null;
          occupation?: string | null;
          personal_website?: string | null;
          photo_path?: string | null;
          preferred_pronouns?: string | null;
          status?: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          archived_at?: string | null;
          created_at?: string;
          employer?: string | null;
          family_name?: string | null;
          full_name?: never;
          gender?: string | null;
          given_name?: string;
          id?: string;
          labels?: string[];
          middle_name?: string | null;
          nickname?: string | null;
          notes?: string | null;
          occupation?: string | null;
          personal_website?: string | null;
          photo_path?: string | null;
          preferred_pronouns?: string | null;
          status?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [];
      };
      domains: {
        Row: {
          account_id: string | null;
          auto_renew: boolean | null;
          created_at: string | null;
          currency: string | null;
          dns_provider: string | null;
          domain: string;
          expires_at: string | null;
          id: string;
          nameservers: string | null;
          notes: string | null;
          plan: string | null;
          registered_at: string | null;
          registrar: string | null;
          renewal_price: number | null;
          source: string | null;
          status: string | null;
          updated_at: string | null;
        };
        ComputedFields: never;
        Insert: {
          account_id?: string | null;
          auto_renew?: boolean | null;
          created_at?: string | null;
          currency?: string | null;
          dns_provider?: string | null;
          domain: string;
          expires_at?: string | null;
          id?: string;
          nameservers?: string | null;
          notes?: string | null;
          plan?: string | null;
          registered_at?: string | null;
          registrar?: string | null;
          renewal_price?: number | null;
          source?: string | null;
          status?: string | null;
          updated_at?: string | null;
        };
        Update: {
          account_id?: string | null;
          auto_renew?: boolean | null;
          created_at?: string | null;
          currency?: string | null;
          dns_provider?: string | null;
          domain?: string;
          expires_at?: string | null;
          id?: string;
          nameservers?: string | null;
          notes?: string | null;
          plan?: string | null;
          registered_at?: string | null;
          registrar?: string | null;
          renewal_price?: number | null;
          source?: string | null;
          status?: string | null;
          updated_at?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: "domains_account_id_fkey";
            columns: ["account_id"];
            isOneToOne: false;
            referencedRelation: "accounts";
            referencedColumns: ["id"];
          },
        ];
      };
      electronics: {
        Row: {
          account_id: string | null;
          brand: string | null;
          category: string | null;
          category_id: string | null;
          condition: string | null;
          created_at: string;
          currency: string;
          id: string;
          image_url: string | null;
          location: string | null;
          location_id: string | null;
          model: string | null;
          name: string;
          notes: string | null;
          order_id: string | null;
          order_ref: string | null;
          price: number | null;
          purchase_date: string | null;
          retailer: string | null;
          retailer_id: string | null;
          serial_number: string | null;
          source: string | null;
          status: string;
          updated_at: string;
          warranty_until: string | null;
        };
        ComputedFields: never;
        Insert: {
          account_id?: string | null;
          brand?: string | null;
          category?: string | null;
          category_id?: string | null;
          condition?: string | null;
          created_at?: string;
          currency?: string;
          id?: string;
          image_url?: string | null;
          location?: string | null;
          location_id?: string | null;
          model?: string | null;
          name: string;
          notes?: string | null;
          order_id?: string | null;
          order_ref?: string | null;
          price?: number | null;
          purchase_date?: string | null;
          retailer?: string | null;
          retailer_id?: string | null;
          serial_number?: string | null;
          source?: string | null;
          status?: string;
          updated_at?: string;
          warranty_until?: string | null;
        };
        Update: {
          account_id?: string | null;
          brand?: string | null;
          category?: string | null;
          category_id?: string | null;
          condition?: string | null;
          created_at?: string;
          currency?: string;
          id?: string;
          image_url?: string | null;
          location?: string | null;
          location_id?: string | null;
          model?: string | null;
          name?: string;
          notes?: string | null;
          order_id?: string | null;
          order_ref?: string | null;
          price?: number | null;
          purchase_date?: string | null;
          retailer?: string | null;
          retailer_id?: string | null;
          serial_number?: string | null;
          source?: string | null;
          status?: string;
          updated_at?: string;
          warranty_until?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: "electronics_account_id_fkey";
            columns: ["account_id"];
            isOneToOne: false;
            referencedRelation: "accounts";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "electronics_category_id_fkey";
            columns: ["category_id"];
            isOneToOne: false;
            referencedRelation: "categories";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "electronics_location_id_fkey";
            columns: ["location_id"];
            isOneToOne: false;
            referencedRelation: "locations";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "electronics_order_id_fkey";
            columns: ["order_id"];
            isOneToOne: false;
            referencedRelation: "orders";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "electronics_retailer_id_fkey";
            columns: ["retailer_id"];
            isOneToOne: false;
            referencedRelation: "retailers";
            referencedColumns: ["id"];
          },
        ];
      };
      equipment: {
        Row: {
          brand: string | null;
          brand_id: string | null;
          category: string | null;
          created_at: string | null;
          currency: string | null;
          id: string;
          name: string;
          notes: string | null;
          order_ref: string | null;
          price: number | null;
          purchase_date: string | null;
          retailer: string | null;
          retailer_id: string | null;
          source: string | null;
          status: string | null;
          updated_at: string | null;
        };
        ComputedFields: never;
        Insert: {
          brand?: string | null;
          brand_id?: string | null;
          category?: string | null;
          created_at?: string | null;
          currency?: string | null;
          id?: string;
          name: string;
          notes?: string | null;
          order_ref?: string | null;
          price?: number | null;
          purchase_date?: string | null;
          retailer?: string | null;
          retailer_id?: string | null;
          source?: string | null;
          status?: string | null;
          updated_at?: string | null;
        };
        Update: {
          brand?: string | null;
          brand_id?: string | null;
          category?: string | null;
          created_at?: string | null;
          currency?: string | null;
          id?: string;
          name?: string;
          notes?: string | null;
          order_ref?: string | null;
          price?: number | null;
          purchase_date?: string | null;
          retailer?: string | null;
          retailer_id?: string | null;
          source?: string | null;
          status?: string | null;
          updated_at?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: "equipment_brand_id_fkey";
            columns: ["brand_id"];
            isOneToOne: false;
            referencedRelation: "brands";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "equipment_order_ref_fkey";
            columns: ["order_ref"];
            isOneToOne: false;
            referencedRelation: "orders";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "equipment_retailer_id_fkey";
            columns: ["retailer_id"];
            isOneToOne: false;
            referencedRelation: "retailers";
            referencedColumns: ["id"];
          },
        ];
      };
      exchange_rate_fetches: {
        Row: {
          collected_at: string | null;
          currencies: string;
          error: string | null;
          id: number;
          request_id: number;
          requested_at: string;
          rows_written: number | null;
          status_code: number | null;
        };
        ComputedFields: never;
        Insert: {
          collected_at?: string | null;
          currencies: string;
          error?: string | null;
          id?: never;
          request_id: number;
          requested_at?: string;
          rows_written?: number | null;
          status_code?: number | null;
        };
        Update: {
          collected_at?: string | null;
          currencies?: string;
          error?: string | null;
          id?: never;
          request_id?: number;
          requested_at?: string;
          rows_written?: number | null;
          status_code?: number | null;
        };
        Relationships: [];
      };
      exchange_rates: {
        Row: {
          created_at: string | null;
          currency: string;
          id: string;
          quoted_on: string;
          rate_nok: number;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string | null;
          currency: string;
          id?: string;
          quoted_on: string;
          rate_nok: number;
        };
        Update: {
          created_at?: string | null;
          currency?: string;
          id?: string;
          quoted_on?: string;
          rate_nok?: number;
        };
        Relationships: [];
      };
      finn_selling: {
        Row: {
          asking_price_nok: number | null;
          buyer_name: string | null;
          calendar_event_id: string | null;
          category: string | null;
          condition: string | null;
          created_at: string;
          description: string | null;
          fiks_ferdig_enabled: boolean;
          finn_kode: string | null;
          finn_url: string | null;
          id: string;
          listed_at: string | null;
          min_price_nok: number | null;
          notes: string | null;
          pickup_at: string | null;
          sold_at: string | null;
          sold_price_nok: number | null;
          source_id: string | null;
          source_table: string | null;
          status: string;
          title: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          asking_price_nok?: number | null;
          buyer_name?: string | null;
          calendar_event_id?: string | null;
          category?: string | null;
          condition?: string | null;
          created_at?: string;
          description?: string | null;
          fiks_ferdig_enabled?: boolean;
          finn_kode?: string | null;
          finn_url?: string | null;
          id?: string;
          listed_at?: string | null;
          min_price_nok?: number | null;
          notes?: string | null;
          pickup_at?: string | null;
          sold_at?: string | null;
          sold_price_nok?: number | null;
          source_id?: string | null;
          source_table?: string | null;
          status?: string;
          title: string;
          updated_at?: string;
        };
        Update: {
          asking_price_nok?: number | null;
          buyer_name?: string | null;
          calendar_event_id?: string | null;
          category?: string | null;
          condition?: string | null;
          created_at?: string;
          description?: string | null;
          fiks_ferdig_enabled?: boolean;
          finn_kode?: string | null;
          finn_url?: string | null;
          id?: string;
          listed_at?: string | null;
          min_price_nok?: number | null;
          notes?: string | null;
          pickup_at?: string | null;
          sold_at?: string | null;
          sold_price_nok?: number | null;
          source_id?: string | null;
          source_table?: string | null;
          status?: string;
          title?: string;
          updated_at?: string;
        };
        Relationships: [];
      };
      finn_watchlist: {
        Row: {
          brand: string | null;
          category: string | null;
          condition_preference: string | null;
          created_at: string;
          fiks_ferdig_ok: boolean;
          finn_search_url: string | null;
          found_finn_url: string | null;
          id: string;
          last_checked_at: string | null;
          last_error: string | null;
          location_preference: string | null;
          max_price_nok: number | null;
          model: string | null;
          notes: string | null;
          priority: number;
          search_query: string | null;
          status: string;
          title: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          brand?: string | null;
          category?: string | null;
          condition_preference?: string | null;
          created_at?: string;
          fiks_ferdig_ok?: boolean;
          finn_search_url?: string | null;
          found_finn_url?: string | null;
          id?: string;
          last_checked_at?: string | null;
          last_error?: string | null;
          location_preference?: string | null;
          max_price_nok?: number | null;
          model?: string | null;
          notes?: string | null;
          priority?: number;
          search_query?: string | null;
          status?: string;
          title: string;
          updated_at?: string;
        };
        Update: {
          brand?: string | null;
          category?: string | null;
          condition_preference?: string | null;
          created_at?: string;
          fiks_ferdig_ok?: boolean;
          finn_search_url?: string | null;
          found_finn_url?: string | null;
          id?: string;
          last_checked_at?: string | null;
          last_error?: string | null;
          location_preference?: string | null;
          max_price_nok?: number | null;
          model?: string | null;
          notes?: string | null;
          priority?: number;
          search_query?: string | null;
          status?: string;
          title?: string;
          updated_at?: string;
        };
        Relationships: [];
      };
      finn_watchlist_matches: {
        Row: {
          created_at: string;
          dismissed: boolean;
          fiks_ferdig: boolean;
          finn_kode: string;
          finn_url: string;
          first_seen_at: string;
          id: string;
          image_url: string | null;
          is_active: boolean;
          last_seen_at: string;
          location: string | null;
          price_nok: number | null;
          raw_metadata: Json | null;
          shipping_available: boolean;
          title: string;
          updated_at: string;
          watchlist_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          dismissed?: boolean;
          fiks_ferdig?: boolean;
          finn_kode: string;
          finn_url: string;
          first_seen_at?: string;
          id?: string;
          image_url?: string | null;
          is_active?: boolean;
          last_seen_at?: string;
          location?: string | null;
          price_nok?: number | null;
          raw_metadata?: Json | null;
          shipping_available?: boolean;
          title: string;
          updated_at?: string;
          watchlist_id: string;
        };
        Update: {
          created_at?: string;
          dismissed?: boolean;
          fiks_ferdig?: boolean;
          finn_kode?: string;
          finn_url?: string;
          first_seen_at?: string;
          id?: string;
          image_url?: string | null;
          is_active?: boolean;
          last_seen_at?: string;
          location?: string | null;
          price_nok?: number | null;
          raw_metadata?: Json | null;
          shipping_available?: boolean;
          title?: string;
          updated_at?: string;
          watchlist_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: "finn_watchlist_matches_watchlist_id_fkey";
            columns: ["watchlist_id"];
            isOneToOne: false;
            referencedRelation: "finn_watchlist";
            referencedColumns: ["id"];
          },
        ];
      };
      game_achievements: {
        Row: {
          achievement_profile_id: string;
          achievements_total: number | null;
          achievements_unlocked: number | null;
          completion_pct: number | null;
          created_at: string | null;
          game_name: string;
          game_title_id: string;
          gamerscore: number | null;
          id: string;
          inventory_game_name: string | null;
          inventory_item_id: string | null;
          inventory_platform: string | null;
          last_played_at: string | null;
          last_synced_at: string | null;
          notes: string | null;
          platform: string | null;
          playtime_hours: number | null;
          profile_game_url: string | null;
          score: number | null;
          source: string;
          username: string;
        };
        ComputedFields: never;
        Insert: {
          achievement_profile_id: string;
          achievements_total?: number | null;
          achievements_unlocked?: number | null;
          completion_pct?: number | null;
          created_at?: string | null;
          game_name: string;
          game_title_id: string;
          gamerscore?: number | null;
          id?: string;
          inventory_game_name?: string | null;
          inventory_item_id?: string | null;
          inventory_platform?: string | null;
          last_played_at?: string | null;
          last_synced_at?: string | null;
          notes?: string | null;
          platform?: string | null;
          playtime_hours?: number | null;
          profile_game_url?: string | null;
          score?: number | null;
          source: string;
          username: string;
        };
        Update: {
          achievement_profile_id?: string;
          achievements_total?: number | null;
          achievements_unlocked?: number | null;
          completion_pct?: number | null;
          created_at?: string | null;
          game_name?: string;
          game_title_id?: string;
          gamerscore?: number | null;
          id?: string;
          inventory_game_name?: string | null;
          inventory_item_id?: string | null;
          inventory_platform?: string | null;
          last_played_at?: string | null;
          last_synced_at?: string | null;
          notes?: string | null;
          platform?: string | null;
          playtime_hours?: number | null;
          profile_game_url?: string | null;
          score?: number | null;
          source?: string;
          username?: string;
        };
        Relationships: [
          {
            foreignKeyName: "game_achievements_achievement_profile_id_fkey";
            columns: ["achievement_profile_id"];
            isOneToOne: false;
            referencedRelation: "achievement_profiles";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "game_achievements_achievement_profile_id_fkey";
            columns: ["achievement_profile_id"];
            isOneToOne: false;
            referencedRelation: "profile_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "game_achievements_game_id_fkey";
            columns: ["inventory_item_id"];
            isOneToOne: false;
            referencedRelation: "games";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "game_achievements_game_id_fkey";
            columns: ["inventory_item_id"];
            isOneToOne: false;
            referencedRelation: "games_full";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "game_achievements_game_id_fkey";
            columns: ["inventory_item_id"];
            isOneToOne: false;
            referencedRelation: "games_library";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "game_achievements_game_title_id_fkey";
            columns: ["game_title_id"];
            isOneToOne: false;
            referencedRelation: "game_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "game_achievements_game_title_id_fkey";
            columns: ["game_title_id"];
            isOneToOne: false;
            referencedRelation: "game_titles";
            referencedColumns: ["id"];
          },
        ];
      };
      game_genres: {
        Row: {
          game_title_id: string;
          genre: string;
        };
        ComputedFields: never;
        Insert: {
          game_title_id: string;
          genre: string;
        };
        Update: {
          game_title_id?: string;
          genre?: string;
        };
        Relationships: [
          {
            foreignKeyName: "game_genres_game_title_id_fkey";
            columns: ["game_title_id"];
            isOneToOne: false;
            referencedRelation: "game_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "game_genres_game_title_id_fkey";
            columns: ["game_title_id"];
            isOneToOne: false;
            referencedRelation: "game_titles";
            referencedColumns: ["id"];
          },
        ];
      };
      game_preferences: {
        Row: {
          created_at: string;
          game_title_id: string;
          id: string;
          noted_at: string | null;
          platform: string | null;
          reason: string | null;
          source: string | null;
          updated_at: string;
          verdict: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          game_title_id: string;
          id?: string;
          noted_at?: string | null;
          platform?: string | null;
          reason?: string | null;
          source?: string | null;
          updated_at?: string;
          verdict: string;
        };
        Update: {
          created_at?: string;
          game_title_id?: string;
          id?: string;
          noted_at?: string | null;
          platform?: string | null;
          reason?: string | null;
          source?: string | null;
          updated_at?: string;
          verdict?: string;
        };
        Relationships: [
          {
            foreignKeyName: "game_preferences_game_title_id_fkey";
            columns: ["game_title_id"];
            isOneToOne: false;
            referencedRelation: "game_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "game_preferences_game_title_id_fkey";
            columns: ["game_title_id"];
            isOneToOne: false;
            referencedRelation: "game_titles";
            referencedColumns: ["id"];
          },
        ];
      };
      game_price_snapshots: {
        Row: {
          checked_at: string;
          created_at: string;
          discount_pct: number | null;
          id: string;
          listing_id: string;
          on_geforce_now: boolean | null;
          price_nok: number | null;
          regular_price_nok: number | null;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          checked_at?: string;
          created_at?: string;
          discount_pct?: number | null;
          id?: string;
          listing_id: string;
          on_geforce_now?: boolean | null;
          price_nok?: number | null;
          regular_price_nok?: number | null;
          updated_at?: string;
        };
        Update: {
          checked_at?: string;
          created_at?: string;
          discount_pct?: number | null;
          id?: string;
          listing_id?: string;
          on_geforce_now?: boolean | null;
          price_nok?: number | null;
          regular_price_nok?: number | null;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: "game_price_snapshots_listing_id_fkey";
            columns: ["listing_id"];
            isOneToOne: false;
            referencedRelation: "game_store_listings";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "game_price_snapshots_listing_id_fkey";
            columns: ["listing_id"];
            isOneToOne: false;
            referencedRelation: "game_wishlist_full";
            referencedColumns: ["listing_id"];
          },
        ];
      };
      game_store_listings: {
        Row: {
          apple_tv_support: boolean | null;
          controller_support: boolean | null;
          country: string;
          created_at: string;
          discount_pct: number | null;
          game_title_id: string;
          has_game_center: boolean | null;
          has_iap: boolean | null;
          id: string;
          is_coming_soon: boolean | null;
          is_free: boolean | null;
          last_checked_at: string | null;
          last_error: string | null;
          on_geforce_now: boolean | null;
          price_nok: number | null;
          regular_price_nok: number | null;
          store: string;
          store_item_id: string;
          store_url: string | null;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          apple_tv_support?: boolean | null;
          controller_support?: boolean | null;
          country?: string;
          created_at?: string;
          discount_pct?: number | null;
          game_title_id: string;
          has_game_center?: boolean | null;
          has_iap?: boolean | null;
          id?: string;
          is_coming_soon?: boolean | null;
          is_free?: boolean | null;
          last_checked_at?: string | null;
          last_error?: string | null;
          on_geforce_now?: boolean | null;
          price_nok?: number | null;
          regular_price_nok?: number | null;
          store: string;
          store_item_id: string;
          store_url?: string | null;
          updated_at?: string;
        };
        Update: {
          apple_tv_support?: boolean | null;
          controller_support?: boolean | null;
          country?: string;
          created_at?: string;
          discount_pct?: number | null;
          game_title_id?: string;
          has_game_center?: boolean | null;
          has_iap?: boolean | null;
          id?: string;
          is_coming_soon?: boolean | null;
          is_free?: boolean | null;
          last_checked_at?: string | null;
          last_error?: string | null;
          on_geforce_now?: boolean | null;
          price_nok?: number | null;
          regular_price_nok?: number | null;
          store?: string;
          store_item_id?: string;
          store_url?: string | null;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: "game_store_listings_game_title_id_fkey";
            columns: ["game_title_id"];
            isOneToOne: false;
            referencedRelation: "game_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "game_store_listings_game_title_id_fkey";
            columns: ["game_title_id"];
            isOneToOne: false;
            referencedRelation: "game_titles";
            referencedColumns: ["id"];
          },
        ];
      };
      game_tags: {
        Row: {
          game_title_id: string;
          tag: string;
        };
        ComputedFields: never;
        Insert: {
          game_title_id: string;
          tag: string;
        };
        Update: {
          game_title_id?: string;
          tag?: string;
        };
        Relationships: [
          {
            foreignKeyName: "game_tags_game_title_id_fkey";
            columns: ["game_title_id"];
            isOneToOne: false;
            referencedRelation: "game_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "game_tags_game_title_id_fkey";
            columns: ["game_title_id"];
            isOneToOne: false;
            referencedRelation: "game_titles";
            referencedColumns: ["id"];
          },
        ];
      };
      game_titles: {
        Row: {
          app_store_id: number | null;
          app_store_last_updated_at: string | null;
          cover_url: string | null;
          developer: string | null;
          developer_id: string | null;
          developers: string | null;
          existing_developer: string | null;
          existing_genre: string | null;
          existing_publisher: string | null;
          existing_release_year: string | null;
          existing_source: string | null;
          genre: string | null;
          header_image: string | null;
          hero_image: string | null;
          id: string;
          igdb_aggregated_rating: number | null;
          igdb_id: number | null;
          igdb_last_updated_at: string | null;
          igdb_rating: number | null;
          igdb_rating_count: number | null;
          image_url: string | null;
          metacritic_score: string | null;
          metacritic_url: string | null;
          normalized_title: string;
          notes: string | null;
          owned_platforms: string | null;
          publisher: string | null;
          publisher_id: string | null;
          publishers: string | null;
          ra_game_id: number | null;
          ra_last_updated_at: string | null;
          release_date: string | null;
          release_year: number | null;
          short_description: string | null;
          source_urls: string | null;
          steam_appid: string | null;
          steam_last_updated_at: string | null;
          steam_match_method: string | null;
          steam_name: string | null;
          steam_name_exact: string | null;
          steam_platforms: string | null;
          tags: string[] | null;
          title: string;
          wikidata_platforms: string | null;
          wikidata_qid: string | null;
        };
        ComputedFields: never;
        Insert: {
          app_store_id?: number | null;
          app_store_last_updated_at?: string | null;
          cover_url?: string | null;
          developer?: string | null;
          developer_id?: string | null;
          developers?: string | null;
          existing_developer?: string | null;
          existing_genre?: string | null;
          existing_publisher?: string | null;
          existing_release_year?: string | null;
          existing_source?: string | null;
          genre?: string | null;
          header_image?: string | null;
          hero_image?: string | null;
          id?: string;
          igdb_aggregated_rating?: number | null;
          igdb_id?: number | null;
          igdb_last_updated_at?: string | null;
          igdb_rating?: number | null;
          igdb_rating_count?: number | null;
          image_url?: string | null;
          metacritic_score?: string | null;
          metacritic_url?: string | null;
          normalized_title: string;
          notes?: string | null;
          owned_platforms?: string | null;
          publisher?: string | null;
          publisher_id?: string | null;
          publishers?: string | null;
          ra_game_id?: number | null;
          ra_last_updated_at?: string | null;
          release_date?: string | null;
          release_year?: number | null;
          short_description?: string | null;
          source_urls?: string | null;
          steam_appid?: string | null;
          steam_last_updated_at?: string | null;
          steam_match_method?: string | null;
          steam_name?: string | null;
          steam_name_exact?: string | null;
          steam_platforms?: string | null;
          tags?: string[] | null;
          title: string;
          wikidata_platforms?: string | null;
          wikidata_qid?: string | null;
        };
        Update: {
          app_store_id?: number | null;
          app_store_last_updated_at?: string | null;
          cover_url?: string | null;
          developer?: string | null;
          developer_id?: string | null;
          developers?: string | null;
          existing_developer?: string | null;
          existing_genre?: string | null;
          existing_publisher?: string | null;
          existing_release_year?: string | null;
          existing_source?: string | null;
          genre?: string | null;
          header_image?: string | null;
          hero_image?: string | null;
          id?: string;
          igdb_aggregated_rating?: number | null;
          igdb_id?: number | null;
          igdb_last_updated_at?: string | null;
          igdb_rating?: number | null;
          igdb_rating_count?: number | null;
          image_url?: string | null;
          metacritic_score?: string | null;
          metacritic_url?: string | null;
          normalized_title?: string;
          notes?: string | null;
          owned_platforms?: string | null;
          publisher?: string | null;
          publisher_id?: string | null;
          publishers?: string | null;
          ra_game_id?: number | null;
          ra_last_updated_at?: string | null;
          release_date?: string | null;
          release_year?: number | null;
          short_description?: string | null;
          source_urls?: string | null;
          steam_appid?: string | null;
          steam_last_updated_at?: string | null;
          steam_match_method?: string | null;
          steam_name?: string | null;
          steam_name_exact?: string | null;
          steam_platforms?: string | null;
          tags?: string[] | null;
          title?: string;
          wikidata_platforms?: string | null;
          wikidata_qid?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: "game_titles_developer_id_fkey";
            columns: ["developer_id"];
            isOneToOne: false;
            referencedRelation: "companies";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "game_titles_developer_id_fkey";
            columns: ["developer_id"];
            isOneToOne: false;
            referencedRelation: "company_games";
            referencedColumns: ["record_id"];
          },
          {
            foreignKeyName: "game_titles_developer_id_fkey";
            columns: ["developer_id"];
            isOneToOne: false;
            referencedRelation: "company_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "game_titles_publisher_id_fkey";
            columns: ["publisher_id"];
            isOneToOne: false;
            referencedRelation: "companies";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "game_titles_publisher_id_fkey";
            columns: ["publisher_id"];
            isOneToOne: false;
            referencedRelation: "company_games";
            referencedColumns: ["record_id"];
          },
          {
            foreignKeyName: "game_titles_publisher_id_fkey";
            columns: ["publisher_id"];
            isOneToOne: false;
            referencedRelation: "company_pages";
            referencedColumns: ["id"];
          },
        ];
      };
      game_wishlist: {
        Row: {
          added_at: string | null;
          created_at: string;
          game_title_id: string;
          id: string;
          notes: string | null;
          priority: number;
          removed_at: string | null;
          status: string;
          store: string;
          store_item_id: string;
          store_url: string | null;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          added_at?: string | null;
          created_at?: string;
          game_title_id: string;
          id?: string;
          notes?: string | null;
          priority?: number;
          removed_at?: string | null;
          status?: string;
          store: string;
          store_item_id: string;
          store_url?: string | null;
          updated_at?: string;
        };
        Update: {
          added_at?: string | null;
          created_at?: string;
          game_title_id?: string;
          id?: string;
          notes?: string | null;
          priority?: number;
          removed_at?: string | null;
          status?: string;
          store?: string;
          store_item_id?: string;
          store_url?: string | null;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: "game_wishlist_game_title_id_fkey";
            columns: ["game_title_id"];
            isOneToOne: false;
            referencedRelation: "game_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "game_wishlist_game_title_id_fkey";
            columns: ["game_title_id"];
            isOneToOne: false;
            referencedRelation: "game_titles";
            referencedColumns: ["id"];
          },
        ];
      };
      games: {
        Row: {
          account_id: string | null;
          achievements_total: number | null;
          achievements_unlocked: number | null;
          completion_pct: number | null;
          condition: string | null;
          confidence: string | null;
          created_at: string | null;
          currency: string | null;
          external_id: string | null;
          format: string | null;
          game_title_id: string;
          id: string;
          is_favourite: boolean | null;
          last_played_at: string | null;
          last_used_at: string | null;
          location: string | null;
          name: string;
          notes: string | null;
          order_id: string | null;
          order_ref: string | null;
          ownership_status: string;
          platform: string | null;
          platform_id: string | null;
          playtime_2weeks_hours: number | null;
          playtime_hours: number | null;
          price: number | null;
          price_known: boolean | null;
          product_url: string | null;
          purchase_date: string | null;
          quantity: number | null;
          retailer: string | null;
          retailer_id: string | null;
          source_date: string | null;
          source_subject: string | null;
          status: string | null;
          subcategory: string | null;
          updated_at: string | null;
        };
        ComputedFields: never;
        Insert: {
          account_id?: string | null;
          achievements_total?: number | null;
          achievements_unlocked?: number | null;
          completion_pct?: number | null;
          condition?: string | null;
          confidence?: string | null;
          created_at?: string | null;
          currency?: string | null;
          external_id?: string | null;
          format?: string | null;
          game_title_id: string;
          id: string;
          is_favourite?: boolean | null;
          last_played_at?: string | null;
          last_used_at?: string | null;
          location?: string | null;
          name: string;
          notes?: string | null;
          order_id?: string | null;
          order_ref?: string | null;
          ownership_status: string;
          platform?: string | null;
          platform_id?: string | null;
          playtime_2weeks_hours?: number | null;
          playtime_hours?: number | null;
          price?: number | null;
          price_known?: boolean | null;
          product_url?: string | null;
          purchase_date?: string | null;
          quantity?: number | null;
          retailer?: string | null;
          retailer_id?: string | null;
          source_date?: string | null;
          source_subject?: string | null;
          status?: string | null;
          subcategory?: string | null;
          updated_at?: string | null;
        };
        Update: {
          account_id?: string | null;
          achievements_total?: number | null;
          achievements_unlocked?: number | null;
          completion_pct?: number | null;
          condition?: string | null;
          confidence?: string | null;
          created_at?: string | null;
          currency?: string | null;
          external_id?: string | null;
          format?: string | null;
          game_title_id?: string;
          id?: string;
          is_favourite?: boolean | null;
          last_played_at?: string | null;
          last_used_at?: string | null;
          location?: string | null;
          name?: string;
          notes?: string | null;
          order_id?: string | null;
          order_ref?: string | null;
          ownership_status?: string;
          platform?: string | null;
          platform_id?: string | null;
          playtime_2weeks_hours?: number | null;
          playtime_hours?: number | null;
          price?: number | null;
          price_known?: boolean | null;
          product_url?: string | null;
          purchase_date?: string | null;
          quantity?: number | null;
          retailer?: string | null;
          retailer_id?: string | null;
          source_date?: string | null;
          source_subject?: string | null;
          status?: string | null;
          subcategory?: string | null;
          updated_at?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: "games_account_id_fkey";
            columns: ["account_id"];
            isOneToOne: false;
            referencedRelation: "accounts";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "games_game_title_id_fkey";
            columns: ["game_title_id"];
            isOneToOne: false;
            referencedRelation: "game_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "games_game_title_id_fkey";
            columns: ["game_title_id"];
            isOneToOne: false;
            referencedRelation: "game_titles";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "games_order_ref_fkey";
            columns: ["order_ref"];
            isOneToOne: false;
            referencedRelation: "orders";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "games_platform_id_fkey";
            columns: ["platform_id"];
            isOneToOne: false;
            referencedRelation: "platforms";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "games_retailer_id_fkey";
            columns: ["retailer_id"];
            isOneToOne: false;
            referencedRelation: "retailers";
            referencedColumns: ["id"];
          },
        ];
      };
      gift_cards: {
        Row: {
          converted_to_id: string | null;
          created_at: string;
          currency: string;
          expires_at: string | null;
          id: string;
          issuer: string;
          merchant: string | null;
          notes: string | null;
          order_reference: string | null;
          original_amount: number | null;
          purchased_at: string | null;
          received_from: string | null;
          remaining_amount: number | null;
          source_type: string;
          status: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          converted_to_id?: string | null;
          created_at?: string;
          currency?: string;
          expires_at?: string | null;
          id?: string;
          issuer: string;
          merchant?: string | null;
          notes?: string | null;
          order_reference?: string | null;
          original_amount?: number | null;
          purchased_at?: string | null;
          received_from?: string | null;
          remaining_amount?: number | null;
          source_type: string;
          status?: string;
          updated_at?: string;
        };
        Update: {
          converted_to_id?: string | null;
          created_at?: string;
          currency?: string;
          expires_at?: string | null;
          id?: string;
          issuer?: string;
          merchant?: string | null;
          notes?: string | null;
          order_reference?: string | null;
          original_amount?: number | null;
          purchased_at?: string | null;
          received_from?: string | null;
          remaining_amount?: number | null;
          source_type?: string;
          status?: string;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: "gift_cards_converted_to_id_fkey";
            columns: ["converted_to_id"];
            isOneToOne: false;
            referencedRelation: "gift_cards";
            referencedColumns: ["id"];
          },
        ];
      };
      gift_givers: {
        Row: {
          contact_id: string;
          created_at: string;
          gift_id: string;
        };
        ComputedFields: never;
        Insert: {
          contact_id: string;
          created_at?: string;
          gift_id: string;
        };
        Update: {
          contact_id?: string;
          created_at?: string;
          gift_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: "gift_givers_contact_id_fkey";
            columns: ["contact_id"];
            isOneToOne: false;
            referencedRelation: "contacts";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "gift_givers_gift_id_fkey";
            columns: ["gift_id"];
            isOneToOne: false;
            referencedRelation: "gifts";
            referencedColumns: ["id"];
          },
        ];
      };
      gifts: {
        Row: {
          brand: string | null;
          brand_id: string | null;
          category: string;
          clothing_item_id: string | null;
          color: string | null;
          created_at: string;
          equipment_id: string | null;
          from_person: string | null;
          id: string;
          item_name: string;
          material: string | null;
          notes: string | null;
          occasion: string | null;
          outcome: string;
          received_date: string;
          size: string | null;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          brand?: string | null;
          brand_id?: string | null;
          category: string;
          clothing_item_id?: string | null;
          color?: string | null;
          created_at?: string;
          equipment_id?: string | null;
          from_person?: string | null;
          id?: string;
          item_name: string;
          material?: string | null;
          notes?: string | null;
          occasion?: string | null;
          outcome?: string;
          received_date?: string;
          size?: string | null;
          updated_at?: string;
        };
        Update: {
          brand?: string | null;
          brand_id?: string | null;
          category?: string;
          clothing_item_id?: string | null;
          color?: string | null;
          created_at?: string;
          equipment_id?: string | null;
          from_person?: string | null;
          id?: string;
          item_name?: string;
          material?: string | null;
          notes?: string | null;
          occasion?: string | null;
          outcome?: string;
          received_date?: string;
          size?: string | null;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: "gifts_brand_id_fkey";
            columns: ["brand_id"];
            isOneToOne: false;
            referencedRelation: "brands";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "gifts_clothing_item_id_fkey";
            columns: ["clothing_item_id"];
            isOneToOne: false;
            referencedRelation: "clothing_full";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "gifts_clothing_item_id_fkey";
            columns: ["clothing_item_id"];
            isOneToOne: false;
            referencedRelation: "clothing_items";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "gifts_clothing_item_id_fkey";
            columns: ["clothing_item_id"];
            isOneToOne: false;
            referencedRelation: "wardrobe";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "gifts_clothing_item_id_fkey";
            columns: ["clothing_item_id"];
            isOneToOne: false;
            referencedRelation: "wardrobe_usage";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "gifts_equipment_id_fkey";
            columns: ["equipment_id"];
            isOneToOne: false;
            referencedRelation: "equipment";
            referencedColumns: ["id"];
          },
        ];
      };
      health_measurements: {
        Row: {
          bmi: number | null;
          created_at: string;
          id: string;
          is_assigned: boolean;
          measured_at: string;
          metric_type: string;
          notes: string | null;
          source: string;
          source_account: string | null;
          unit: string;
          value: number;
        };
        ComputedFields: never;
        Insert: {
          bmi?: number | null;
          created_at?: string;
          id?: string;
          is_assigned?: boolean;
          measured_at: string;
          metric_type: string;
          notes?: string | null;
          source: string;
          source_account?: string | null;
          unit: string;
          value: number;
        };
        Update: {
          bmi?: number | null;
          created_at?: string;
          id?: string;
          is_assigned?: boolean;
          measured_at?: string;
          metric_type?: string;
          notes?: string | null;
          source?: string;
          source_account?: string | null;
          unit?: string;
          value?: number;
        };
        Relationships: [];
      };
      listening_arrivals: {
        Row: {
          day: string;
          latest_at: string;
          play_count: number;
        };
        ComputedFields: never;
        Insert: {
          day: string;
          latest_at: string;
          play_count: number;
        };
        Update: {
          day?: string;
          latest_at?: string;
          play_count?: number;
        };
        Relationships: [];
      };
      listening_history: {
        Row: {
          account_id: string | null;
          album_id: string | null;
          artist_id: string | null;
          created_at: string;
          id: string;
          ms_played: number | null;
          played_at: string;
          source: string | null;
          track_id: string | null;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          account_id?: string | null;
          album_id?: string | null;
          artist_id?: string | null;
          created_at?: string;
          id?: string;
          ms_played?: number | null;
          played_at?: string;
          source?: string | null;
          track_id?: string | null;
          updated_at?: string;
        };
        Update: {
          account_id?: string | null;
          album_id?: string | null;
          artist_id?: string | null;
          created_at?: string;
          id?: string;
          ms_played?: number | null;
          played_at?: string;
          source?: string | null;
          track_id?: string | null;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: "listening_history_account_id_fkey";
            columns: ["account_id"];
            isOneToOne: false;
            referencedRelation: "accounts";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "listening_history_album_id_fkey";
            columns: ["album_id"];
            isOneToOne: false;
            referencedRelation: "album_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "listening_history_album_id_fkey";
            columns: ["album_id"];
            isOneToOne: false;
            referencedRelation: "albums";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "listening_history_artist_id_fkey";
            columns: ["artist_id"];
            isOneToOne: false;
            referencedRelation: "artist_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "listening_history_artist_id_fkey";
            columns: ["artist_id"];
            isOneToOne: false;
            referencedRelation: "artists";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "listening_history_track_id_fkey";
            columns: ["track_id"];
            isOneToOne: false;
            referencedRelation: "track_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "listening_history_track_id_fkey";
            columns: ["track_id"];
            isOneToOne: false;
            referencedRelation: "track_years";
            referencedColumns: ["record_id"];
          },
          {
            foreignKeyName: "listening_history_track_id_fkey";
            columns: ["track_id"];
            isOneToOne: false;
            referencedRelation: "tracks";
            referencedColumns: ["id"];
          },
        ];
      };
      locations: {
        Row: {
          city: string | null;
          country: string | null;
          created_at: string;
          id: string;
          name: string;
          notes: string | null;
          type: string | null;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          city?: string | null;
          country?: string | null;
          created_at?: string;
          id?: string;
          name: string;
          notes?: string | null;
          type?: string | null;
          updated_at?: string;
        };
        Update: {
          city?: string | null;
          country?: string | null;
          created_at?: string;
          id?: string;
          name?: string;
          notes?: string | null;
          type?: string | null;
          updated_at?: string;
        };
        Relationships: [];
      };
      media_items: {
        Row: {
          account_id: string | null;
          category_id: string | null;
          created_at: string;
          creator: string | null;
          currency: string;
          format: string | null;
          genre: string | null;
          id: string;
          image_url: string | null;
          media_type: string;
          notes: string | null;
          order_id: string | null;
          order_ref: string | null;
          platform: string | null;
          price: number | null;
          purchase_date: string | null;
          rating: number | null;
          release_year: number | null;
          retailer: string | null;
          retailer_id: string | null;
          source: string | null;
          status: string;
          title: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          account_id?: string | null;
          category_id?: string | null;
          created_at?: string;
          creator?: string | null;
          currency?: string;
          format?: string | null;
          genre?: string | null;
          id?: string;
          image_url?: string | null;
          media_type: string;
          notes?: string | null;
          order_id?: string | null;
          order_ref?: string | null;
          platform?: string | null;
          price?: number | null;
          purchase_date?: string | null;
          rating?: number | null;
          release_year?: number | null;
          retailer?: string | null;
          retailer_id?: string | null;
          source?: string | null;
          status?: string;
          title: string;
          updated_at?: string;
        };
        Update: {
          account_id?: string | null;
          category_id?: string | null;
          created_at?: string;
          creator?: string | null;
          currency?: string;
          format?: string | null;
          genre?: string | null;
          id?: string;
          image_url?: string | null;
          media_type?: string;
          notes?: string | null;
          order_id?: string | null;
          order_ref?: string | null;
          platform?: string | null;
          price?: number | null;
          purchase_date?: string | null;
          rating?: number | null;
          release_year?: number | null;
          retailer?: string | null;
          retailer_id?: string | null;
          source?: string | null;
          status?: string;
          title?: string;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: "media_items_account_id_fkey";
            columns: ["account_id"];
            isOneToOne: false;
            referencedRelation: "accounts";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "media_items_category_id_fkey";
            columns: ["category_id"];
            isOneToOne: false;
            referencedRelation: "categories";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "media_items_order_id_fkey";
            columns: ["order_id"];
            isOneToOne: false;
            referencedRelation: "orders";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "media_items_retailer_id_fkey";
            columns: ["retailer_id"];
            isOneToOne: false;
            referencedRelation: "retailers";
            referencedColumns: ["id"];
          },
        ];
      };
      movies: {
        Row: {
          candidates_note: string | null;
          category_id: string | null;
          confidence: string | null;
          country: string | null;
          created_at: string;
          director: string | null;
          genres: string[];
          id: string;
          image_url: string | null;
          imdb_id: string | null;
          language: string | null;
          letterboxd_url: string | null;
          match_method: string | null;
          original_title: string | null;
          overview: string | null;
          release_year: number | null;
          runtime_min: number | null;
          title: string;
          tmdb_id: number | null;
          updated_at: string;
          wikidata_id: string | null;
          wikipedia_url: string | null;
        };
        ComputedFields: never;
        Insert: {
          candidates_note?: string | null;
          category_id?: string | null;
          confidence?: string | null;
          country?: string | null;
          created_at?: string;
          director?: string | null;
          genres?: string[];
          id?: string;
          image_url?: string | null;
          imdb_id?: string | null;
          language?: string | null;
          letterboxd_url?: string | null;
          match_method?: string | null;
          original_title?: string | null;
          overview?: string | null;
          release_year?: number | null;
          runtime_min?: number | null;
          title: string;
          tmdb_id?: number | null;
          updated_at?: string;
          wikidata_id?: string | null;
          wikipedia_url?: string | null;
        };
        Update: {
          candidates_note?: string | null;
          category_id?: string | null;
          confidence?: string | null;
          country?: string | null;
          created_at?: string;
          director?: string | null;
          genres?: string[];
          id?: string;
          image_url?: string | null;
          imdb_id?: string | null;
          language?: string | null;
          letterboxd_url?: string | null;
          match_method?: string | null;
          original_title?: string | null;
          overview?: string | null;
          release_year?: number | null;
          runtime_min?: number | null;
          title?: string;
          tmdb_id?: number | null;
          updated_at?: string;
          wikidata_id?: string | null;
          wikipedia_url?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: "movies_category_id_fkey";
            columns: ["category_id"];
            isOneToOne: false;
            referencedRelation: "categories";
            referencedColumns: ["id"];
          },
        ];
      };
      order_items: {
        Row: {
          category: string | null;
          created_at: string;
          id: string;
          item_name: string;
          line_no: number;
          line_type: string;
          notes: string | null;
          order_id: string;
          price: number;
          quantity: number | null;
          unit_price: number | null;
          vat_percent: number | null;
        };
        ComputedFields: never;
        Insert: {
          category?: string | null;
          created_at?: string;
          id?: string;
          item_name: string;
          line_no: number;
          line_type?: string;
          notes?: string | null;
          order_id: string;
          price: number;
          quantity?: number | null;
          unit_price?: number | null;
          vat_percent?: number | null;
        };
        Update: {
          category?: string | null;
          created_at?: string;
          id?: string;
          item_name?: string;
          line_no?: number;
          line_type?: string;
          notes?: string | null;
          order_id?: string;
          price?: number;
          quantity?: number | null;
          unit_price?: number | null;
          vat_percent?: number | null;
        };
        Relationships: [
          {
            foreignKeyName: "order_items_order_id_fkey";
            columns: ["order_id"];
            isOneToOne: false;
            referencedRelation: "orders";
            referencedColumns: ["id"];
          },
        ];
      };
      orders: {
        Row: {
          account_id: string | null;
          currency: string | null;
          id: string;
          notes: string | null;
          order_id: string | null;
          purchase_date: string | null;
          retailer: string;
          retailer_id: string | null;
          source_date: string | null;
          source_subject: string | null;
          total: number | null;
        };
        ComputedFields: never;
        Insert: {
          account_id?: string | null;
          currency?: string | null;
          id?: string;
          notes?: string | null;
          order_id?: string | null;
          purchase_date?: string | null;
          retailer: string;
          retailer_id?: string | null;
          source_date?: string | null;
          source_subject?: string | null;
          total?: number | null;
        };
        Update: {
          account_id?: string | null;
          currency?: string | null;
          id?: string;
          notes?: string | null;
          order_id?: string | null;
          purchase_date?: string | null;
          retailer?: string;
          retailer_id?: string | null;
          source_date?: string | null;
          source_subject?: string | null;
          total?: number | null;
        };
        Relationships: [
          {
            foreignKeyName: "orders_account_id_fkey";
            columns: ["account_id"];
            isOneToOne: false;
            referencedRelation: "accounts";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "orders_retailer_id_fkey";
            columns: ["retailer_id"];
            isOneToOne: false;
            referencedRelation: "retailers";
            referencedColumns: ["id"];
          },
        ];
      };
      outfit_items: {
        Row: {
          clothing_item_id: string | null;
          created_at: string;
          equipment_id: string | null;
          id: string;
          notes: string | null;
          outfit_id: string;
        };
        ComputedFields: never;
        Insert: {
          clothing_item_id?: string | null;
          created_at?: string;
          equipment_id?: string | null;
          id?: string;
          notes?: string | null;
          outfit_id: string;
        };
        Update: {
          clothing_item_id?: string | null;
          created_at?: string;
          equipment_id?: string | null;
          id?: string;
          notes?: string | null;
          outfit_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: "outfit_items_clothing_item_id_fkey";
            columns: ["clothing_item_id"];
            isOneToOne: false;
            referencedRelation: "clothing_full";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "outfit_items_clothing_item_id_fkey";
            columns: ["clothing_item_id"];
            isOneToOne: false;
            referencedRelation: "clothing_items";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "outfit_items_clothing_item_id_fkey";
            columns: ["clothing_item_id"];
            isOneToOne: false;
            referencedRelation: "wardrobe";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "outfit_items_clothing_item_id_fkey";
            columns: ["clothing_item_id"];
            isOneToOne: false;
            referencedRelation: "wardrobe_usage";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "outfit_items_equipment_id_fkey";
            columns: ["equipment_id"];
            isOneToOne: false;
            referencedRelation: "equipment";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "outfit_items_outfit_id_fkey";
            columns: ["outfit_id"];
            isOneToOne: false;
            referencedRelation: "outfits";
            referencedColumns: ["id"];
          },
        ];
      };
      outfits: {
        Row: {
          created_at: string;
          event_id: string | null;
          id: string;
          notes: string | null;
          occasion: string | null;
          photo_path: string | null;
          rating: number | null;
          temperature_c: number | null;
          updated_at: string;
          weather: string | null;
          worn_date: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          event_id?: string | null;
          id?: string;
          notes?: string | null;
          occasion?: string | null;
          photo_path?: string | null;
          rating?: number | null;
          temperature_c?: number | null;
          updated_at?: string;
          weather?: string | null;
          worn_date: string;
        };
        Update: {
          created_at?: string;
          event_id?: string | null;
          id?: string;
          notes?: string | null;
          occasion?: string | null;
          photo_path?: string | null;
          rating?: number | null;
          temperature_c?: number | null;
          updated_at?: string;
          weather?: string | null;
          worn_date?: string;
        };
        Relationships: [
          {
            foreignKeyName: "outfits_event_id_fkey";
            columns: ["event_id"];
            isOneToOne: false;
            referencedRelation: "tickets_events";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "outfits_event_id_fkey";
            columns: ["event_id"];
            isOneToOne: false;
            referencedRelation: "upcoming_events";
            referencedColumns: ["id"];
          },
        ];
      };
      personal_profile: {
        Row: {
          created_at: string;
          date_of_birth: string | null;
          employer: string | null;
          family_name: string | null;
          full_name: string | null;
          gender: string | null;
          given_name: string;
          id: string;
          middle_name: string | null;
          nationality: string | null;
          nickname: string | null;
          occupation: string | null;
          personal_website: string | null;
          photo_path: string | null;
          preferred_pronouns: string | null;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          date_of_birth?: string | null;
          employer?: string | null;
          family_name?: string | null;
          full_name?: never;
          gender?: string | null;
          given_name: string;
          id?: string;
          middle_name?: string | null;
          nationality?: string | null;
          nickname?: string | null;
          occupation?: string | null;
          personal_website?: string | null;
          photo_path?: string | null;
          preferred_pronouns?: string | null;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          date_of_birth?: string | null;
          employer?: string | null;
          family_name?: string | null;
          full_name?: never;
          gender?: string | null;
          given_name?: string;
          id?: string;
          middle_name?: string | null;
          nationality?: string | null;
          nickname?: string | null;
          occupation?: string | null;
          personal_website?: string | null;
          photo_path?: string | null;
          preferred_pronouns?: string | null;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [];
      };
      platforms: {
        Row: {
          id: string;
          name: string;
        };
        ComputedFields: never;
        Insert: {
          id?: string;
          name: string;
        };
        Update: {
          id?: string;
          name?: string;
        };
        Relationships: [];
      };
      playlist_tracks: {
        Row: {
          added_at: string;
          created_at: string;
          id: string;
          playlist_id: string;
          position: number | null;
          track_id: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          added_at?: string;
          created_at?: string;
          id?: string;
          playlist_id: string;
          position?: number | null;
          track_id: string;
          updated_at?: string;
        };
        Update: {
          added_at?: string;
          created_at?: string;
          id?: string;
          playlist_id?: string;
          position?: number | null;
          track_id?: string;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: "playlist_tracks_playlist_id_fkey";
            columns: ["playlist_id"];
            isOneToOne: false;
            referencedRelation: "playlists";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "playlist_tracks_track_id_fkey";
            columns: ["track_id"];
            isOneToOne: false;
            referencedRelation: "track_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "playlist_tracks_track_id_fkey";
            columns: ["track_id"];
            isOneToOne: false;
            referencedRelation: "track_years";
            referencedColumns: ["record_id"];
          },
          {
            foreignKeyName: "playlist_tracks_track_id_fkey";
            columns: ["track_id"];
            isOneToOne: false;
            referencedRelation: "tracks";
            referencedColumns: ["id"];
          },
        ];
      };
      playlists: {
        Row: {
          account_id: string | null;
          category_id: string | null;
          created_at: string;
          description: string | null;
          id: string;
          image_url: string | null;
          name: string;
          owner: string | null;
          source: string | null;
          spotify_id: string | null;
          track_count: number | null;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          account_id?: string | null;
          category_id?: string | null;
          created_at?: string;
          description?: string | null;
          id?: string;
          image_url?: string | null;
          name: string;
          owner?: string | null;
          source?: string | null;
          spotify_id?: string | null;
          track_count?: number | null;
          updated_at?: string;
        };
        Update: {
          account_id?: string | null;
          category_id?: string | null;
          created_at?: string;
          description?: string | null;
          id?: string;
          image_url?: string | null;
          name?: string;
          owner?: string | null;
          source?: string | null;
          spotify_id?: string | null;
          track_count?: number | null;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: "playlists_account_id_fkey";
            columns: ["account_id"];
            isOneToOne: false;
            referencedRelation: "accounts";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "playlists_category_id_fkey";
            columns: ["category_id"];
            isOneToOne: false;
            referencedRelation: "categories";
            referencedColumns: ["id"];
          },
        ];
      };
      podcast_episodes: {
        Row: {
          created_at: string;
          description: string | null;
          duration_ms: number | null;
          id: string;
          image_url: string | null;
          podcast_id: string;
          published_at: string | null;
          spotify_id: string | null;
          title: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          description?: string | null;
          duration_ms?: number | null;
          id?: string;
          image_url?: string | null;
          podcast_id: string;
          published_at?: string | null;
          spotify_id?: string | null;
          title: string;
          updated_at?: string;
        };
        Update: {
          created_at?: string;
          description?: string | null;
          duration_ms?: number | null;
          id?: string;
          image_url?: string | null;
          podcast_id?: string;
          published_at?: string | null;
          spotify_id?: string | null;
          title?: string;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: "podcast_episodes_podcast_id_fkey";
            columns: ["podcast_id"];
            isOneToOne: false;
            referencedRelation: "podcast_library";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "podcast_episodes_podcast_id_fkey";
            columns: ["podcast_id"];
            isOneToOne: false;
            referencedRelation: "podcast_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "podcast_episodes_podcast_id_fkey";
            columns: ["podcast_id"];
            isOneToOne: false;
            referencedRelation: "podcasts";
            referencedColumns: ["id"];
          },
        ];
      };
      podcast_listening: {
        Row: {
          account_id: string | null;
          completed: boolean;
          created_at: string;
          episode_id: string | null;
          id: string;
          played_at: string;
          podcast_id: string | null;
          progress_pct: number | null;
          source: string | null;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          account_id?: string | null;
          completed?: boolean;
          created_at?: string;
          episode_id?: string | null;
          id?: string;
          played_at?: string;
          podcast_id?: string | null;
          progress_pct?: number | null;
          source?: string | null;
          updated_at?: string;
        };
        Update: {
          account_id?: string | null;
          completed?: boolean;
          created_at?: string;
          episode_id?: string | null;
          id?: string;
          played_at?: string;
          podcast_id?: string | null;
          progress_pct?: number | null;
          source?: string | null;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: "podcast_listening_account_id_fkey";
            columns: ["account_id"];
            isOneToOne: false;
            referencedRelation: "accounts";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "podcast_listening_episode_id_fkey";
            columns: ["episode_id"];
            isOneToOne: false;
            referencedRelation: "podcast_episodes";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "podcast_listening_podcast_id_fkey";
            columns: ["podcast_id"];
            isOneToOne: false;
            referencedRelation: "podcast_library";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "podcast_listening_podcast_id_fkey";
            columns: ["podcast_id"];
            isOneToOne: false;
            referencedRelation: "podcast_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "podcast_listening_podcast_id_fkey";
            columns: ["podcast_id"];
            isOneToOne: false;
            referencedRelation: "podcasts";
            referencedColumns: ["id"];
          },
        ];
      };
      podcasts: {
        Row: {
          account_id: string | null;
          apple_id: string | null;
          category_id: string | null;
          created_at: string;
          description: string | null;
          feed_url: string | null;
          genre: string | null;
          host: string | null;
          id: string;
          image_url: string | null;
          is_active: boolean;
          publisher: string | null;
          spotify_id: string | null;
          title: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          account_id?: string | null;
          apple_id?: string | null;
          category_id?: string | null;
          created_at?: string;
          description?: string | null;
          feed_url?: string | null;
          genre?: string | null;
          host?: string | null;
          id?: string;
          image_url?: string | null;
          is_active?: boolean;
          publisher?: string | null;
          spotify_id?: string | null;
          title: string;
          updated_at?: string;
        };
        Update: {
          account_id?: string | null;
          apple_id?: string | null;
          category_id?: string | null;
          created_at?: string;
          description?: string | null;
          feed_url?: string | null;
          genre?: string | null;
          host?: string | null;
          id?: string;
          image_url?: string | null;
          is_active?: boolean;
          publisher?: string | null;
          spotify_id?: string | null;
          title?: string;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: "podcasts_account_id_fkey";
            columns: ["account_id"];
            isOneToOne: false;
            referencedRelation: "accounts";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "podcasts_category_id_fkey";
            columns: ["category_id"];
            isOneToOne: false;
            referencedRelation: "categories";
            referencedColumns: ["id"];
          },
        ];
      };
      profile_addresses: {
        Row: {
          address_line1: string;
          address_line2: string | null;
          city: string;
          country_code: string;
          created_at: string;
          id: string;
          is_primary: boolean;
          label: string;
          postal_code: string | null;
          profile_id: string;
          region: string | null;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          address_line1: string;
          address_line2?: string | null;
          city: string;
          country_code: string;
          created_at?: string;
          id?: string;
          is_primary?: boolean;
          label?: string;
          postal_code?: string | null;
          profile_id: string;
          region?: string | null;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          address_line1?: string;
          address_line2?: string | null;
          city?: string;
          country_code?: string;
          created_at?: string;
          id?: string;
          is_primary?: boolean;
          label?: string;
          postal_code?: string | null;
          profile_id?: string;
          region?: string | null;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: "profile_addresses_profile_id_user_id_fkey";
            columns: ["profile_id", "user_id"];
            isOneToOne: false;
            referencedRelation: "personal_profile";
            referencedColumns: ["id", "user_id"];
          },
        ];
      };
      profile_emails: {
        Row: {
          created_at: string;
          email: string;
          id: string;
          is_primary: boolean;
          label: string;
          profile_id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          email: string;
          id?: string;
          is_primary?: boolean;
          label?: string;
          profile_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          email?: string;
          id?: string;
          is_primary?: boolean;
          label?: string;
          profile_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: "profile_emails_profile_id_user_id_fkey";
            columns: ["profile_id", "user_id"];
            isOneToOne: false;
            referencedRelation: "personal_profile";
            referencedColumns: ["id", "user_id"];
          },
        ];
      };
      profile_phone_numbers: {
        Row: {
          created_at: string;
          id: string;
          is_primary: boolean;
          label: string;
          phone_number: string;
          profile_id: string;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          is_primary?: boolean;
          label?: string;
          phone_number: string;
          profile_id: string;
          updated_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          is_primary?: boolean;
          label?: string;
          phone_number?: string;
          profile_id?: string;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: "profile_phone_numbers_profile_id_user_id_fkey";
            columns: ["profile_id", "user_id"];
            isOneToOne: false;
            referencedRelation: "personal_profile";
            referencedColumns: ["id", "user_id"];
          },
        ];
      };
      profile_social_profiles: {
        Row: {
          created_at: string;
          id: string;
          platform: string;
          profile_id: string;
          updated_at: string;
          url: string;
          user_id: string;
          username: string | null;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          platform: string;
          profile_id: string;
          updated_at?: string;
          url: string;
          user_id: string;
          username?: string | null;
        };
        Update: {
          created_at?: string;
          id?: string;
          platform?: string;
          profile_id?: string;
          updated_at?: string;
          url?: string;
          user_id?: string;
          username?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: "profile_social_profiles_profile_id_user_id_fkey";
            columns: ["profile_id", "user_id"];
            isOneToOne: false;
            referencedRelation: "personal_profile";
            referencedColumns: ["id", "user_id"];
          },
        ];
      };
      record_lists: {
        Row: {
          position: number;
          record_type: string;
          shape: string;
          title: string;
          view_name: string;
        };
        ComputedFields: never;
        Insert: {
          position: number;
          record_type: string;
          shape?: string;
          title: string;
          view_name: string;
        };
        Update: {
          position?: number;
          record_type?: string;
          shape?: string;
          title?: string;
          view_name?: string;
        };
        Relationships: [
          {
            foreignKeyName: "record_lists_record_type_fkey";
            columns: ["record_type"];
            isOneToOne: false;
            referencedRelation: "record_pages";
            referencedColumns: ["name"];
          },
          {
            foreignKeyName: "record_lists_record_type_fkey";
            columns: ["record_type"];
            isOneToOne: false;
            referencedRelation: "record_types";
            referencedColumns: ["name"];
          },
        ];
      };
      record_types: {
        Row: {
          name: string;
          view_name: string;
        };
        ComputedFields: never;
        Insert: {
          name: string;
          view_name: string;
        };
        Update: {
          name?: string;
          view_name?: string;
        };
        Relationships: [];
      };
      relationship_types: {
        Row: {
          category: string;
          created_at: string;
          id: string;
          inverse_type_id: string | null;
          is_symmetric: boolean;
          label: string;
        };
        ComputedFields: never;
        Insert: {
          category: string;
          created_at?: string;
          id: string;
          inverse_type_id?: string | null;
          is_symmetric?: boolean;
          label: string;
        };
        Update: {
          category?: string;
          created_at?: string;
          id?: string;
          inverse_type_id?: string | null;
          is_symmetric?: boolean;
          label?: string;
        };
        Relationships: [
          {
            foreignKeyName: "relationship_types_inverse_type_id_fkey";
            columns: ["inverse_type_id"];
            isOneToOne: false;
            referencedRelation: "relationship_types";
            referencedColumns: ["id"];
          },
        ];
      };
      retailers: {
        Row: {
          id: string;
          name: string;
        };
        ComputedFields: never;
        Insert: {
          id?: string;
          name: string;
        };
        Update: {
          id?: string;
          name?: string;
        };
        Relationships: [];
      };
      section_lists: {
        Row: {
          choices_label: string | null;
          choices_view: string | null;
          notes_view: string | null;
          position: number;
          rows_in: string | null;
          section: string;
          shape: string;
          slug: string;
          title: string;
          totals_view: string | null;
          view_name: string;
        };
        ComputedFields: never;
        Insert: {
          choices_label?: string | null;
          choices_view?: string | null;
          notes_view?: string | null;
          position: number;
          rows_in?: string | null;
          section: string;
          shape?: string;
          slug?: never;
          title: string;
          totals_view?: string | null;
          view_name: string;
        };
        Update: {
          choices_label?: string | null;
          choices_view?: string | null;
          notes_view?: string | null;
          position?: number;
          rows_in?: string | null;
          section?: string;
          shape?: string;
          slug?: never;
          title?: string;
          totals_view?: string | null;
          view_name?: string;
        };
        Relationships: [];
      };
      settings: {
        Row: {
          fetches_details: boolean;
          hidden_sections: string[];
          muted: string[];
          shows_details: boolean;
          summary_hour: number | null;
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          fetches_details?: boolean;
          hidden_sections?: string[];
          muted?: string[];
          shows_details?: boolean;
          summary_hour?: number | null;
          updated_at?: string;
          user_id?: string;
        };
        Update: {
          fetches_details?: boolean;
          hidden_sections?: string[];
          muted?: string[];
          shows_details?: boolean;
          summary_hour?: number | null;
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [];
      };
      subscriptions: {
        Row: {
          account: string | null;
          account_id: string | null;
          auto_renew: boolean | null;
          billing_period: string | null;
          category: string | null;
          category_id: string | null;
          created_at: string | null;
          currency: string | null;
          current_price_checked_at: string | null;
          current_price_researched: number | null;
          end_date: string | null;
          first_seen: string | null;
          id: string;
          last_seen: string | null;
          notes: string | null;
          plan: string | null;
          price: number | null;
          provider: string | null;
          renewal_count: number | null;
          renewal_date: string | null;
          service: string;
          source: string | null;
          start_date: string | null;
          status: string;
          store: string | null;
          updated_at: string | null;
        };
        ComputedFields: never;
        Insert: {
          account?: string | null;
          account_id?: string | null;
          auto_renew?: boolean | null;
          billing_period?: string | null;
          category?: string | null;
          category_id?: string | null;
          created_at?: string | null;
          currency?: string | null;
          current_price_checked_at?: string | null;
          current_price_researched?: number | null;
          end_date?: string | null;
          first_seen?: string | null;
          id?: string;
          last_seen?: string | null;
          notes?: string | null;
          plan?: string | null;
          price?: number | null;
          provider?: string | null;
          renewal_count?: number | null;
          renewal_date?: string | null;
          service: string;
          source?: string | null;
          start_date?: string | null;
          status?: string;
          store?: string | null;
          updated_at?: string | null;
        };
        Update: {
          account?: string | null;
          account_id?: string | null;
          auto_renew?: boolean | null;
          billing_period?: string | null;
          category?: string | null;
          category_id?: string | null;
          created_at?: string | null;
          currency?: string | null;
          current_price_checked_at?: string | null;
          current_price_researched?: number | null;
          end_date?: string | null;
          first_seen?: string | null;
          id?: string;
          last_seen?: string | null;
          notes?: string | null;
          plan?: string | null;
          price?: number | null;
          provider?: string | null;
          renewal_count?: number | null;
          renewal_date?: string | null;
          service?: string;
          source?: string | null;
          start_date?: string | null;
          status?: string;
          store?: string | null;
          updated_at?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: "subscriptions_account_id_fkey";
            columns: ["account_id"];
            isOneToOne: false;
            referencedRelation: "accounts";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "subscriptions_category_id_fkey";
            columns: ["category_id"];
            isOneToOne: false;
            referencedRelation: "categories";
            referencedColumns: ["id"];
          },
        ];
      };
      tickets_events: {
        Row: {
          account_id: string | null;
          city: string | null;
          created_at: string;
          currency: string;
          event_date: string | null;
          event_type: string | null;
          id: string;
          notes: string | null;
          order_id: string | null;
          order_ref: string | null;
          price: number | null;
          quantity: number;
          retailer: string | null;
          retailer_id: string | null;
          source: string | null;
          status: string;
          title: string;
          updated_at: string;
          venue: string | null;
        };
        ComputedFields: never;
        Insert: {
          account_id?: string | null;
          city?: string | null;
          created_at?: string;
          currency?: string;
          event_date?: string | null;
          event_type?: string | null;
          id?: string;
          notes?: string | null;
          order_id?: string | null;
          order_ref?: string | null;
          price?: number | null;
          quantity?: number;
          retailer?: string | null;
          retailer_id?: string | null;
          source?: string | null;
          status?: string;
          title: string;
          updated_at?: string;
          venue?: string | null;
        };
        Update: {
          account_id?: string | null;
          city?: string | null;
          created_at?: string;
          currency?: string;
          event_date?: string | null;
          event_type?: string | null;
          id?: string;
          notes?: string | null;
          order_id?: string | null;
          order_ref?: string | null;
          price?: number | null;
          quantity?: number;
          retailer?: string | null;
          retailer_id?: string | null;
          source?: string | null;
          status?: string;
          title?: string;
          updated_at?: string;
          venue?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: "tickets_events_account_id_fkey";
            columns: ["account_id"];
            isOneToOne: false;
            referencedRelation: "accounts";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "tickets_events_order_id_fkey";
            columns: ["order_id"];
            isOneToOne: false;
            referencedRelation: "orders";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "tickets_events_retailer_id_fkey";
            columns: ["retailer_id"];
            isOneToOne: false;
            referencedRelation: "retailers";
            referencedColumns: ["id"];
          },
        ];
      };
      track_rankings: {
        Row: {
          artist_id: string;
          period: string;
          play_count: number;
          position: number;
          title: string;
          track_id: string;
        };
        ComputedFields: never;
        Insert: {
          artist_id: string;
          period: string;
          play_count: number;
          position: number;
          title: string;
          track_id: string;
        };
        Update: {
          artist_id?: string;
          period?: string;
          play_count?: number;
          position?: number;
          title?: string;
          track_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: "track_rankings_artist_id_fkey";
            columns: ["artist_id"];
            isOneToOne: false;
            referencedRelation: "artist_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "track_rankings_artist_id_fkey";
            columns: ["artist_id"];
            isOneToOne: false;
            referencedRelation: "artists";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "track_rankings_track_id_fkey";
            columns: ["track_id"];
            isOneToOne: false;
            referencedRelation: "track_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "track_rankings_track_id_fkey";
            columns: ["track_id"];
            isOneToOne: false;
            referencedRelation: "track_years";
            referencedColumns: ["record_id"];
          },
          {
            foreignKeyName: "track_rankings_track_id_fkey";
            columns: ["track_id"];
            isOneToOne: false;
            referencedRelation: "tracks";
            referencedColumns: ["id"];
          },
        ];
      };
      tracks: {
        Row: {
          album_id: string | null;
          apple_artist_id: string | null;
          apple_collection_id: string | null;
          apple_track_id: string | null;
          artist_id: string | null;
          confidence: number | null;
          confidence_apple: number | null;
          confidence_deezer: number | null;
          created_at: string;
          deezer_album: string | null;
          deezer_artist: string | null;
          deezer_id: number | null;
          deezer_rank: number | null;
          deezer_title: string | null;
          duration_ms: number | null;
          duration_source: string | null;
          explicit: boolean;
          explicit_source: string | null;
          id: string;
          image_url: string | null;
          isrc: string | null;
          isrc_source: string | null;
          lb_listen_count: number | null;
          match_status: string | null;
          notes: string | null;
          popularity: number | null;
          preview_source: string | null;
          preview_url: string | null;
          sources_used: string | null;
          spotify_id: string | null;
          statsfm_streams: number | null;
          title: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          album_id?: string | null;
          apple_artist_id?: string | null;
          apple_collection_id?: string | null;
          apple_track_id?: string | null;
          artist_id?: string | null;
          confidence?: number | null;
          confidence_apple?: number | null;
          confidence_deezer?: number | null;
          created_at?: string;
          deezer_album?: string | null;
          deezer_artist?: string | null;
          deezer_id?: number | null;
          deezer_rank?: number | null;
          deezer_title?: string | null;
          duration_ms?: number | null;
          duration_source?: string | null;
          explicit?: boolean;
          explicit_source?: string | null;
          id?: string;
          image_url?: string | null;
          isrc?: string | null;
          isrc_source?: string | null;
          lb_listen_count?: number | null;
          match_status?: string | null;
          notes?: string | null;
          popularity?: number | null;
          preview_source?: string | null;
          preview_url?: string | null;
          sources_used?: string | null;
          spotify_id?: string | null;
          statsfm_streams?: number | null;
          title: string;
          updated_at?: string;
        };
        Update: {
          album_id?: string | null;
          apple_artist_id?: string | null;
          apple_collection_id?: string | null;
          apple_track_id?: string | null;
          artist_id?: string | null;
          confidence?: number | null;
          confidence_apple?: number | null;
          confidence_deezer?: number | null;
          created_at?: string;
          deezer_album?: string | null;
          deezer_artist?: string | null;
          deezer_id?: number | null;
          deezer_rank?: number | null;
          deezer_title?: string | null;
          duration_ms?: number | null;
          duration_source?: string | null;
          explicit?: boolean;
          explicit_source?: string | null;
          id?: string;
          image_url?: string | null;
          isrc?: string | null;
          isrc_source?: string | null;
          lb_listen_count?: number | null;
          match_status?: string | null;
          notes?: string | null;
          popularity?: number | null;
          preview_source?: string | null;
          preview_url?: string | null;
          sources_used?: string | null;
          spotify_id?: string | null;
          statsfm_streams?: number | null;
          title?: string;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: "tracks_album_id_fkey";
            columns: ["album_id"];
            isOneToOne: false;
            referencedRelation: "album_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "tracks_album_id_fkey";
            columns: ["album_id"];
            isOneToOne: false;
            referencedRelation: "albums";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "tracks_artist_id_fkey";
            columns: ["artist_id"];
            isOneToOne: false;
            referencedRelation: "artist_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "tracks_artist_id_fkey";
            columns: ["artist_id"];
            isOneToOne: false;
            referencedRelation: "artists";
            referencedColumns: ["id"];
          },
        ];
      };
      travel_bookings: {
        Row: {
          account_id: string | null;
          arrive_at: string | null;
          booking_ref: string | null;
          created_at: string;
          currency: string;
          depart_at: string | null;
          destination: string | null;
          id: string;
          notes: string | null;
          order_id: string | null;
          origin: string | null;
          price: number | null;
          provider: string | null;
          retailer_id: string | null;
          source: string | null;
          status: string;
          type: string | null;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          account_id?: string | null;
          arrive_at?: string | null;
          booking_ref?: string | null;
          created_at?: string;
          currency?: string;
          depart_at?: string | null;
          destination?: string | null;
          id?: string;
          notes?: string | null;
          order_id?: string | null;
          origin?: string | null;
          price?: number | null;
          provider?: string | null;
          retailer_id?: string | null;
          source?: string | null;
          status?: string;
          type?: string | null;
          updated_at?: string;
        };
        Update: {
          account_id?: string | null;
          arrive_at?: string | null;
          booking_ref?: string | null;
          created_at?: string;
          currency?: string;
          depart_at?: string | null;
          destination?: string | null;
          id?: string;
          notes?: string | null;
          order_id?: string | null;
          origin?: string | null;
          price?: number | null;
          provider?: string | null;
          retailer_id?: string | null;
          source?: string | null;
          status?: string;
          type?: string | null;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: "travel_bookings_account_id_fkey";
            columns: ["account_id"];
            isOneToOne: false;
            referencedRelation: "accounts";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "travel_bookings_order_id_fkey";
            columns: ["order_id"];
            isOneToOne: false;
            referencedRelation: "orders";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "travel_bookings_retailer_id_fkey";
            columns: ["retailer_id"];
            isOneToOne: false;
            referencedRelation: "retailers";
            referencedColumns: ["id"];
          },
        ];
      };
      tv_shows: {
        Row: {
          category_id: string | null;
          created_at: string;
          creator: string | null;
          episodes: number | null;
          genres: string[];
          id: string;
          image_url: string | null;
          imdb_id: string | null;
          overview: string | null;
          release_year: number | null;
          seasons: number | null;
          status: string | null;
          title: string;
          tmdb_id: number | null;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          category_id?: string | null;
          created_at?: string;
          creator?: string | null;
          episodes?: number | null;
          genres?: string[];
          id?: string;
          image_url?: string | null;
          imdb_id?: string | null;
          overview?: string | null;
          release_year?: number | null;
          seasons?: number | null;
          status?: string | null;
          title: string;
          tmdb_id?: number | null;
          updated_at?: string;
        };
        Update: {
          category_id?: string | null;
          created_at?: string;
          creator?: string | null;
          episodes?: number | null;
          genres?: string[];
          id?: string;
          image_url?: string | null;
          imdb_id?: string | null;
          overview?: string | null;
          release_year?: number | null;
          seasons?: number | null;
          status?: string | null;
          title?: string;
          tmdb_id?: number | null;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: "tv_shows_category_id_fkey";
            columns: ["category_id"];
            isOneToOne: false;
            referencedRelation: "categories";
            referencedColumns: ["id"];
          },
        ];
      };
      watch_history: {
        Row: {
          account_id: string | null;
          created_at: string;
          episode: number | null;
          id: string;
          movie_id: string | null;
          rating: number | null;
          review: string | null;
          season: number | null;
          source: string | null;
          tv_show_id: string | null;
          updated_at: string;
          watched_at: string;
        };
        ComputedFields: never;
        Insert: {
          account_id?: string | null;
          created_at?: string;
          episode?: number | null;
          id?: string;
          movie_id?: string | null;
          rating?: number | null;
          review?: string | null;
          season?: number | null;
          source?: string | null;
          tv_show_id?: string | null;
          updated_at?: string;
          watched_at?: string;
        };
        Update: {
          account_id?: string | null;
          created_at?: string;
          episode?: number | null;
          id?: string;
          movie_id?: string | null;
          rating?: number | null;
          review?: string | null;
          season?: number | null;
          source?: string | null;
          tv_show_id?: string | null;
          updated_at?: string;
          watched_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: "watch_history_account_id_fkey";
            columns: ["account_id"];
            isOneToOne: false;
            referencedRelation: "accounts";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "watch_history_movie_id_fkey";
            columns: ["movie_id"];
            isOneToOne: false;
            referencedRelation: "film_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "watch_history_movie_id_fkey";
            columns: ["movie_id"];
            isOneToOne: false;
            referencedRelation: "films_by_same_director";
            referencedColumns: ["record_id"];
          },
          {
            foreignKeyName: "watch_history_movie_id_fkey";
            columns: ["movie_id"];
            isOneToOne: false;
            referencedRelation: "films_described";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "watch_history_movie_id_fkey";
            columns: ["movie_id"];
            isOneToOne: false;
            referencedRelation: "movies";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "watch_history_tv_show_id_fkey";
            columns: ["tv_show_id"];
            isOneToOne: false;
            referencedRelation: "series_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "watch_history_tv_show_id_fkey";
            columns: ["tv_show_id"];
            isOneToOne: false;
            referencedRelation: "tv_shows";
            referencedColumns: ["id"];
          },
        ];
      };
      watchlist: {
        Row: {
          account_id: string | null;
          added_at: string;
          created_at: string;
          id: string;
          last_synced_at: string | null;
          letterboxd_film_id: number | null;
          letterboxd_slug: string | null;
          list_position: number | null;
          movie_id: string | null;
          notes: string | null;
          priority: number | null;
          source: string | null;
          tv_show_id: string | null;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          account_id?: string | null;
          added_at?: string;
          created_at?: string;
          id?: string;
          last_synced_at?: string | null;
          letterboxd_film_id?: number | null;
          letterboxd_slug?: string | null;
          list_position?: number | null;
          movie_id?: string | null;
          notes?: string | null;
          priority?: number | null;
          source?: string | null;
          tv_show_id?: string | null;
          updated_at?: string;
        };
        Update: {
          account_id?: string | null;
          added_at?: string;
          created_at?: string;
          id?: string;
          last_synced_at?: string | null;
          letterboxd_film_id?: number | null;
          letterboxd_slug?: string | null;
          list_position?: number | null;
          movie_id?: string | null;
          notes?: string | null;
          priority?: number | null;
          source?: string | null;
          tv_show_id?: string | null;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: "watchlist_account_id_fkey";
            columns: ["account_id"];
            isOneToOne: false;
            referencedRelation: "accounts";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "watchlist_movie_id_fkey";
            columns: ["movie_id"];
            isOneToOne: false;
            referencedRelation: "film_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "watchlist_movie_id_fkey";
            columns: ["movie_id"];
            isOneToOne: false;
            referencedRelation: "films_by_same_director";
            referencedColumns: ["record_id"];
          },
          {
            foreignKeyName: "watchlist_movie_id_fkey";
            columns: ["movie_id"];
            isOneToOne: false;
            referencedRelation: "films_described";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "watchlist_movie_id_fkey";
            columns: ["movie_id"];
            isOneToOne: false;
            referencedRelation: "movies";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "watchlist_tv_show_id_fkey";
            columns: ["tv_show_id"];
            isOneToOne: false;
            referencedRelation: "series_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "watchlist_tv_show_id_fkey";
            columns: ["tv_show_id"];
            isOneToOne: false;
            referencedRelation: "tv_shows";
            referencedColumns: ["id"];
          },
        ];
      };
      youtube_categories: {
        Row: {
          created_at: string;
          description: string | null;
          id: string;
          name: string;
          slug: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          description?: string | null;
          id?: string;
          name: string;
          slug: string;
          updated_at?: string;
        };
        Update: {
          created_at?: string;
          description?: string | null;
          id?: string;
          name?: string;
          slug?: string;
          updated_at?: string;
        };
        Relationships: [];
      };
      youtube_channels: {
        Row: {
          account_id: string | null;
          category_id: string | null;
          channel_id: string;
          country: string | null;
          created_at: string;
          description: string | null;
          handle: string | null;
          id: string;
          image_url: string | null;
          is_subscribed: boolean | null;
          joined_date: string | null;
          keywords: string[];
          last_synced_at: string | null;
          recommendation_outcome: string | null;
          recommendation_outcome_at: string | null;
          recommendation_reason: string | null;
          recommendation_source: string | null;
          recommended_at: string | null;
          relationship_status: string;
          subscribed_at: string | null;
          subscriber_count: number | null;
          title: string;
          tubealfred_channel_url: string | null;
          unsubscribed_at: string | null;
          updated_at: string;
          url: string | null;
          video_count: number | null;
          view_count: number | null;
        };
        ComputedFields: never;
        Insert: {
          account_id?: string | null;
          category_id?: string | null;
          channel_id: string;
          country?: string | null;
          created_at?: string;
          description?: string | null;
          handle?: string | null;
          id?: string;
          image_url?: string | null;
          is_subscribed?: never;
          joined_date?: string | null;
          keywords?: string[];
          last_synced_at?: string | null;
          recommendation_outcome?: string | null;
          recommendation_outcome_at?: string | null;
          recommendation_reason?: string | null;
          recommendation_source?: string | null;
          recommended_at?: string | null;
          relationship_status?: string;
          subscribed_at?: string | null;
          subscriber_count?: number | null;
          title: string;
          tubealfred_channel_url?: string | null;
          unsubscribed_at?: string | null;
          updated_at?: string;
          url?: string | null;
          video_count?: number | null;
          view_count?: number | null;
        };
        Update: {
          account_id?: string | null;
          category_id?: string | null;
          channel_id?: string;
          country?: string | null;
          created_at?: string;
          description?: string | null;
          handle?: string | null;
          id?: string;
          image_url?: string | null;
          is_subscribed?: never;
          joined_date?: string | null;
          keywords?: string[];
          last_synced_at?: string | null;
          recommendation_outcome?: string | null;
          recommendation_outcome_at?: string | null;
          recommendation_reason?: string | null;
          recommendation_source?: string | null;
          recommended_at?: string | null;
          relationship_status?: string;
          subscribed_at?: string | null;
          subscriber_count?: number | null;
          title?: string;
          tubealfred_channel_url?: string | null;
          unsubscribed_at?: string | null;
          updated_at?: string;
          url?: string | null;
          video_count?: number | null;
          view_count?: number | null;
        };
        Relationships: [
          {
            foreignKeyName: "youtube_channels_account_id_fkey";
            columns: ["account_id"];
            isOneToOne: false;
            referencedRelation: "accounts";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "youtube_channels_category_id_fkey";
            columns: ["category_id"];
            isOneToOne: false;
            referencedRelation: "youtube_categories";
            referencedColumns: ["id"];
          },
        ];
      };
      youtube_history: {
        Row: {
          account_id: string | null;
          created_at: string;
          id: string;
          source: string;
          updated_at: string;
          video_id: string;
          watched_at: string;
        };
        ComputedFields: never;
        Insert: {
          account_id?: string | null;
          created_at?: string;
          id?: string;
          source?: string;
          updated_at?: string;
          video_id: string;
          watched_at?: string;
        };
        Update: {
          account_id?: string | null;
          created_at?: string;
          id?: string;
          source?: string;
          updated_at?: string;
          video_id?: string;
          watched_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: "youtube_history_account_id_fkey";
            columns: ["account_id"];
            isOneToOne: false;
            referencedRelation: "accounts";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "youtube_history_video_id_fkey";
            columns: ["video_id"];
            isOneToOne: false;
            referencedRelation: "youtube_recent_uploads";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "youtube_history_video_id_fkey";
            columns: ["video_id"];
            isOneToOne: false;
            referencedRelation: "youtube_videos";
            referencedColumns: ["id"];
          },
        ];
      };
      youtube_likes: {
        Row: {
          channel_title: string | null;
          created_at: string;
          image_url: string | null;
          liked_at: string | null;
          published_at: string | null;
          title: string;
          video_id: string;
          youtube_channel_id: string | null;
        };
        ComputedFields: never;
        Insert: {
          channel_title?: string | null;
          created_at?: string;
          image_url?: string | null;
          liked_at?: string | null;
          published_at?: string | null;
          title: string;
          video_id: string;
          youtube_channel_id?: string | null;
        };
        Update: {
          channel_title?: string | null;
          created_at?: string;
          image_url?: string | null;
          liked_at?: string | null;
          published_at?: string | null;
          title?: string;
          video_id?: string;
          youtube_channel_id?: string | null;
        };
        Relationships: [];
      };
      youtube_videos: {
        Row: {
          channel_id: string;
          comment_count: number | null;
          content_type: string;
          created_at: string;
          description: string | null;
          details_fetched_at: string | null;
          duration_sec: number | null;
          id: string;
          image_url: string | null;
          keywords: string[];
          last_synced_at: string | null;
          like_count: number | null;
          published_at: string | null;
          published_at_precision: string | null;
          published_time_text: string | null;
          title: string;
          updated_at: string;
          url: string | null;
          video_id: string;
          view_count: number | null;
        };
        ComputedFields: never;
        Insert: {
          channel_id: string;
          comment_count?: number | null;
          content_type?: string;
          created_at?: string;
          description?: string | null;
          details_fetched_at?: string | null;
          duration_sec?: number | null;
          id?: string;
          image_url?: string | null;
          keywords?: string[];
          last_synced_at?: string | null;
          like_count?: number | null;
          published_at?: string | null;
          published_at_precision?: string | null;
          published_time_text?: string | null;
          title: string;
          updated_at?: string;
          url?: string | null;
          video_id: string;
          view_count?: number | null;
        };
        Update: {
          channel_id?: string;
          comment_count?: number | null;
          content_type?: string;
          created_at?: string;
          description?: string | null;
          details_fetched_at?: string | null;
          duration_sec?: number | null;
          id?: string;
          image_url?: string | null;
          keywords?: string[];
          last_synced_at?: string | null;
          like_count?: number | null;
          published_at?: string | null;
          published_at_precision?: string | null;
          published_time_text?: string | null;
          title?: string;
          updated_at?: string;
          url?: string | null;
          video_id?: string;
          view_count?: number | null;
        };
        Relationships: [
          {
            foreignKeyName: "youtube_videos_channel_id_fkey";
            columns: ["channel_id"];
            isOneToOne: false;
            referencedRelation: "channel_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "youtube_videos_channel_id_fkey";
            columns: ["channel_id"];
            isOneToOne: false;
            referencedRelation: "youtube_channels";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "youtube_videos_channel_id_fkey";
            columns: ["channel_id"];
            isOneToOne: false;
            referencedRelation: "youtube_channels_overview";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "youtube_videos_channel_id_fkey";
            columns: ["channel_id"];
            isOneToOne: false;
            referencedRelation: "youtube_recent_uploads";
            referencedColumns: ["channel_uuid"];
          },
        ];
      };
    };
    Views: {
      achievement_pages: {
        Row: {
          achievement: string | null;
          description: string | null;
          game: string | null;
          game_link: string | null;
          id: string | null;
          platform: string | null;
          points: number | null;
          poster_image: string | null;
          profile: string | null;
          profile_link: string | null;
          rarity_pct: number | null;
          unlocked_on: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      achievement_profiles_list: {
        Row: {
          complete_pct: number | null;
          games_completed: number | null;
          games_played: number | null;
          position: number | null;
          profile: string | null;
          profile_link: string | null;
          service: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      achievement_unlocks_list: {
        Row: {
          achievement: string | null;
          achievement_link: string | null;
          game: string | null;
          game_link: string | null;
          platform: string | null;
          points: number | null;
          position: number | null;
          poster_image: string | null;
          unlocked_on: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      achievements_by_game: {
        Row: {
          achievements_total: number | null;
          achievements_unlocked: number | null;
          completion_pct: number | null;
          created_at: string | null;
          game_name: string | null;
          gamerscore: number | null;
          id: string | null;
          inventory_game_name: string | null;
          inventory_item_id: string | null;
          inventory_platform: string | null;
          last_played_at: string | null;
          last_synced_at: string | null;
          linked_inventory_name: string | null;
          linked_inventory_platform: string | null;
          notes: string | null;
          platform: string | null;
          playtime_hours: number | null;
          profile_game_url: string | null;
          score: number | null;
          source: string | null;
          username: string | null;
        };
        ComputedFields: never;
        Relationships: [
          {
            foreignKeyName: "game_achievements_game_id_fkey";
            columns: ["inventory_item_id"];
            isOneToOne: false;
            referencedRelation: "games";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "game_achievements_game_id_fkey";
            columns: ["inventory_item_id"];
            isOneToOne: false;
            referencedRelation: "games_full";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "game_achievements_game_id_fkey";
            columns: ["inventory_item_id"];
            isOneToOne: false;
            referencedRelation: "games_library";
            referencedColumns: ["id"];
          },
        ];
      };
      achievements_full: {
        Row: {
          achievements_total: number | null;
          achievements_unlocked: number | null;
          canonical_title: string | null;
          completion_pct: number | null;
          created_at: string | null;
          game_name: string | null;
          game_title_id: string | null;
          gamerscore: number | null;
          id: string | null;
          inventory_game_name: string | null;
          inventory_item_id: string | null;
          inventory_platform: string | null;
          last_played_at: string | null;
          last_synced_at: string | null;
          linked_game_name: string | null;
          notes: string | null;
          platform: string | null;
          playtime_hours: number | null;
          profile_game_url: string | null;
          score: number | null;
          source: string | null;
          username: string | null;
        };
        ComputedFields: never;
        Relationships: [
          {
            foreignKeyName: "game_achievements_game_id_fkey";
            columns: ["inventory_item_id"];
            isOneToOne: false;
            referencedRelation: "games";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "game_achievements_game_id_fkey";
            columns: ["inventory_item_id"];
            isOneToOne: false;
            referencedRelation: "games_full";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "game_achievements_game_id_fkey";
            columns: ["inventory_item_id"];
            isOneToOne: false;
            referencedRelation: "games_library";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "game_achievements_game_title_id_fkey";
            columns: ["game_title_id"];
            isOneToOne: false;
            referencedRelation: "game_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "game_achievements_game_title_id_fkey";
            columns: ["game_title_id"];
            isOneToOne: false;
            referencedRelation: "game_titles";
            referencedColumns: ["id"];
          },
        ];
      };
      active_subscriptions: {
        Row: {
          account: string | null;
          auto_renew: boolean | null;
          billing_period: string | null;
          category: string | null;
          created_at: string | null;
          currency: string | null;
          end_date: string | null;
          first_seen: string | null;
          id: string | null;
          last_seen: string | null;
          notes: string | null;
          plan: string | null;
          price: number | null;
          provider: string | null;
          renewal_count: number | null;
          renewal_date: string | null;
          service: string | null;
          source: string | null;
          start_date: string | null;
          status: string | null;
          store: string | null;
          updated_at: string | null;
        };
        ComputedFields: never;
        Insert: {
          account?: string | null;
          auto_renew?: boolean | null;
          billing_period?: string | null;
          category?: string | null;
          created_at?: string | null;
          currency?: string | null;
          end_date?: string | null;
          first_seen?: string | null;
          id?: string | null;
          last_seen?: string | null;
          notes?: string | null;
          plan?: string | null;
          price?: number | null;
          provider?: string | null;
          renewal_count?: number | null;
          renewal_date?: string | null;
          service?: string | null;
          source?: string | null;
          start_date?: string | null;
          status?: string | null;
          store?: string | null;
          updated_at?: string | null;
        };
        Update: {
          account?: string | null;
          auto_renew?: boolean | null;
          billing_period?: string | null;
          category?: string | null;
          created_at?: string | null;
          currency?: string | null;
          end_date?: string | null;
          first_seen?: string | null;
          id?: string | null;
          last_seen?: string | null;
          notes?: string | null;
          plan?: string | null;
          price?: number | null;
          provider?: string | null;
          renewal_count?: number | null;
          renewal_date?: string | null;
          service?: string | null;
          source?: string | null;
          start_date?: string | null;
          status?: string | null;
          store?: string | null;
          updated_at?: string | null;
        };
        Relationships: [];
      };
      active_warranties: {
        Row: {
          account_id: string | null;
          brand: string | null;
          category: string | null;
          category_id: string | null;
          condition: string | null;
          created_at: string | null;
          currency: string | null;
          id: string | null;
          image_url: string | null;
          location: string | null;
          location_id: string | null;
          model: string | null;
          name: string | null;
          notes: string | null;
          order_id: string | null;
          order_ref: string | null;
          price: number | null;
          purchase_date: string | null;
          retailer: string | null;
          retailer_id: string | null;
          serial_number: string | null;
          source: string | null;
          status: string | null;
          updated_at: string | null;
          warranty_until: string | null;
        };
        ComputedFields: never;
        Insert: {
          account_id?: string | null;
          brand?: string | null;
          category?: string | null;
          category_id?: string | null;
          condition?: string | null;
          created_at?: string | null;
          currency?: string | null;
          id?: string | null;
          image_url?: string | null;
          location?: string | null;
          location_id?: string | null;
          model?: string | null;
          name?: string | null;
          notes?: string | null;
          order_id?: string | null;
          order_ref?: string | null;
          price?: number | null;
          purchase_date?: string | null;
          retailer?: string | null;
          retailer_id?: string | null;
          serial_number?: string | null;
          source?: string | null;
          status?: string | null;
          updated_at?: string | null;
          warranty_until?: string | null;
        };
        Update: {
          account_id?: string | null;
          brand?: string | null;
          category?: string | null;
          category_id?: string | null;
          condition?: string | null;
          created_at?: string | null;
          currency?: string | null;
          id?: string | null;
          image_url?: string | null;
          location?: string | null;
          location_id?: string | null;
          model?: string | null;
          name?: string | null;
          notes?: string | null;
          order_id?: string | null;
          order_ref?: string | null;
          price?: number | null;
          purchase_date?: string | null;
          retailer?: string | null;
          retailer_id?: string | null;
          serial_number?: string | null;
          source?: string | null;
          status?: string | null;
          updated_at?: string | null;
          warranty_until?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: "electronics_account_id_fkey";
            columns: ["account_id"];
            isOneToOne: false;
            referencedRelation: "accounts";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "electronics_category_id_fkey";
            columns: ["category_id"];
            isOneToOne: false;
            referencedRelation: "categories";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "electronics_location_id_fkey";
            columns: ["location_id"];
            isOneToOne: false;
            referencedRelation: "locations";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "electronics_order_id_fkey";
            columns: ["order_id"];
            isOneToOne: false;
            referencedRelation: "orders";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "electronics_retailer_id_fkey";
            columns: ["retailer_id"];
            isOneToOne: false;
            referencedRelation: "retailers";
            referencedColumns: ["id"];
          },
        ];
      };
      album_pages: {
        Row: {
          album: string | null;
          artist: string | null;
          artist_link: string | null;
          id: string | null;
          label: string | null;
          plays: number | null;
          release_year: string | null;
          square_image: string | null;
          tracks: number | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      album_tracks: {
        Row: {
          plays: number | null;
          position: number | null;
          record_id: string | null;
          track: string | null;
          track_link: string | null;
        };
        ComputedFields: never;
        Relationships: [
          {
            foreignKeyName: "listening_history_album_id_fkey";
            columns: ["record_id"];
            isOneToOne: false;
            referencedRelation: "album_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "listening_history_album_id_fkey";
            columns: ["record_id"];
            isOneToOne: false;
            referencedRelation: "albums";
            referencedColumns: ["id"];
          },
        ];
      };
      artist_albums: {
        Row: {
          album: string | null;
          album_link: string | null;
          plays: number | null;
          position: number | null;
          record_id: string | null;
          release_year: string | null;
          square_image: string | null;
        };
        ComputedFields: never;
        Relationships: [
          {
            foreignKeyName: "listening_history_artist_id_fkey";
            columns: ["record_id"];
            isOneToOne: false;
            referencedRelation: "artist_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "listening_history_artist_id_fkey";
            columns: ["record_id"];
            isOneToOne: false;
            referencedRelation: "artists";
            referencedColumns: ["id"];
          },
        ];
      };
      artist_pages: {
        Row: {
          artist: string | null;
          first_played_on: string | null;
          genre: string | null;
          id: string | null;
          last_played_on: string | null;
          plays: number | null;
          square_image: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      artist_tracks: {
        Row: {
          plays: number | null;
          position: number | null;
          record_id: string | null;
          square_image: string | null;
          track: string | null;
          track_link: string | null;
        };
        ComputedFields: never;
        Relationships: [
          {
            foreignKeyName: "listening_history_artist_id_fkey";
            columns: ["record_id"];
            isOneToOne: false;
            referencedRelation: "artist_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "listening_history_artist_id_fkey";
            columns: ["record_id"];
            isOneToOne: false;
            referencedRelation: "artists";
            referencedColumns: ["id"];
          },
        ];
      };
      artist_years: {
        Row: {
          played_year: string | null;
          plays: number | null;
          position: number | null;
          record_id: string | null;
        };
        ComputedFields: never;
        Relationships: [
          {
            foreignKeyName: "listening_history_artist_id_fkey";
            columns: ["record_id"];
            isOneToOne: false;
            referencedRelation: "artist_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "listening_history_artist_id_fkey";
            columns: ["record_id"];
            isOneToOne: false;
            referencedRelation: "artists";
            referencedColumns: ["id"];
          },
        ];
      };
      book_pages: {
        Row: {
          author: string | null;
          book: string | null;
          bought_from: string | null;
          bought_on: string | null;
          description: string | null;
          id: string | null;
          pages: number | null;
          poster_image: string | null;
          price_nok: number | null;
          publisher: string | null;
          release_year: string | null;
          subtitle: string | null;
        };
        ComputedFields: never;
        Insert: {
          author?: string | null;
          book?: string | null;
          bought_from?: never;
          bought_on?: string | null;
          description?: string | null;
          id?: string | null;
          pages?: number | null;
          poster_image?: never;
          price_nok?: never;
          publisher?: string | null;
          release_year?: never;
          subtitle?: string | null;
        };
        Update: {
          author?: string | null;
          book?: string | null;
          bought_from?: never;
          bought_on?: string | null;
          description?: string | null;
          id?: string | null;
          pages?: number | null;
          poster_image?: never;
          price_nok?: never;
          publisher?: string | null;
          release_year?: never;
          subtitle?: string | null;
        };
        Relationships: [];
      };
      books_list: {
        Row: {
          author: string | null;
          book: string | null;
          book_link: string | null;
          bought_on: string | null;
          position: number | null;
          poster_image: string | null;
          price_nok: number | null;
          publisher: string | null;
          release_year: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      channel_pages: {
        Row: {
          category: string | null;
          channel: string | null;
          country: string | null;
          description: string | null;
          id: string | null;
          square_image: string | null;
          started_on: string | null;
          status: string | null;
          subscribers: number | null;
          videos: number | null;
          website: string | null;
          website_link: string | null;
          why: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      channel_videos: {
        Row: {
          minutes: number | null;
          position: number | null;
          published_on: string | null;
          record_id: string | null;
          video: string | null;
          video_link: string | null;
          views: number | null;
          wide_image: string | null;
        };
        ComputedFields: never;
        Relationships: [
          {
            foreignKeyName: "youtube_videos_channel_id_fkey";
            columns: ["record_id"];
            isOneToOne: false;
            referencedRelation: "channel_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "youtube_videos_channel_id_fkey";
            columns: ["record_id"];
            isOneToOne: false;
            referencedRelation: "youtube_channels";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "youtube_videos_channel_id_fkey";
            columns: ["record_id"];
            isOneToOne: false;
            referencedRelation: "youtube_channels_overview";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "youtube_videos_channel_id_fkey";
            columns: ["record_id"];
            isOneToOne: false;
            referencedRelation: "youtube_recent_uploads";
            referencedColumns: ["channel_uuid"];
          },
        ];
      };
      channels_list: {
        Row: {
          category: string | null;
          channel: string | null;
          channel_link: string | null;
          latest_video_on: string | null;
          position: number | null;
          square_image: string | null;
          subscribers: number | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      clothing_full: {
        Row: {
          brand: string | null;
          brand_id: string | null;
          brand_name: string | null;
          colour: string | null;
          condition: string | null;
          confidence: string | null;
          created_at: string | null;
          currency: string | null;
          external_id: string | null;
          fit: string | null;
          id: string | null;
          image_url: string | null;
          is_favourite: boolean | null;
          last_used_at: string | null;
          location: string | null;
          material: string | null;
          name: string | null;
          notes: string | null;
          order_id: string | null;
          order_ref: string | null;
          price: number | null;
          price_known: boolean | null;
          product_url: string | null;
          purchase_date: string | null;
          quantity: number | null;
          retailer: string | null;
          retailer_id: string | null;
          season: string | null;
          size: string | null;
          source_date: string | null;
          source_subject: string | null;
          status: string | null;
          subcategory: string | null;
          tags: string[] | null;
          times_worn: number | null;
          updated_at: string | null;
          wear_count_source: string | null;
        };
        ComputedFields: never;
        Relationships: [
          {
            foreignKeyName: "clothing_items_brand_id_fkey";
            columns: ["brand_id"];
            isOneToOne: false;
            referencedRelation: "brands";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "clothing_items_order_ref_fkey";
            columns: ["order_ref"];
            isOneToOne: false;
            referencedRelation: "orders";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "clothing_items_retailer_id_fkey";
            columns: ["retailer_id"];
            isOneToOne: false;
            referencedRelation: "retailers";
            referencedColumns: ["id"];
          },
        ];
      };
      collection_list: {
        Row: {
          amount: number | null;
          name: string | null;
          position: number | null;
          section_link: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      company_games: {
        Row: {
          game: string | null;
          game_link: string | null;
          part: string | null;
          position: number | null;
          poster_image: string | null;
          record_id: string | null;
          release_year: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      company_pages: {
        Row: {
          company: string | null;
          games: number | null;
          id: string | null;
        };
        ComputedFields: never;
        Insert: {
          company?: string | null;
          games?: never;
          id?: string | null;
        };
        Update: {
          company?: string | null;
          games?: never;
          id?: string | null;
        };
        Relationships: [];
      };
      contact_relationships_expanded: {
        Row: {
          contact_id: string | null;
          created_at: string | null;
          id: string | null;
          related_contact_id: string | null;
          relationship_type_id: string | null;
          user_id: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      film_pages: {
        Row: {
          country: string | null;
          description: string | null;
          director: string | null;
          film: string | null;
          genres: string | null;
          id: string | null;
          imdb: string | null;
          imdb_link: string | null;
          language: string | null;
          letterboxd: string | null;
          letterboxd_link: string | null;
          minutes: number | null;
          original_title: string | null;
          poster_image: string | null;
          release_year: string | null;
          status: string | null;
          wikipedia: string | null;
          wikipedia_link: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      film_watches: {
        Row: {
          position: number | null;
          rating_of_five: number | null;
          record_id: string | null;
          review: string | null;
          watched_on: string | null;
        };
        ComputedFields: never;
        Relationships: [
          {
            foreignKeyName: "watch_history_movie_id_fkey";
            columns: ["record_id"];
            isOneToOne: false;
            referencedRelation: "film_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "watch_history_movie_id_fkey";
            columns: ["record_id"];
            isOneToOne: false;
            referencedRelation: "films_by_same_director";
            referencedColumns: ["record_id"];
          },
          {
            foreignKeyName: "watch_history_movie_id_fkey";
            columns: ["record_id"];
            isOneToOne: false;
            referencedRelation: "films_described";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "watch_history_movie_id_fkey";
            columns: ["record_id"];
            isOneToOne: false;
            referencedRelation: "movies";
            referencedColumns: ["id"];
          },
        ];
      };
      films_by_same_director: {
        Row: {
          film: string | null;
          film_link: string | null;
          position: number | null;
          poster_image: string | null;
          record_id: string | null;
          release_year: string | null;
          status: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      films_described: {
        Row: {
          director: string | null;
          genres: string | null;
          id: string | null;
          status: string | null;
        };
        ComputedFields: never;
        Insert: {
          director?: never;
          genres?: never;
          id?: string | null;
          status?: never;
        };
        Update: {
          director?: never;
          genres?: never;
          id?: string | null;
          status?: never;
        };
        Relationships: [];
      };
      films_list: {
        Row: {
          director: string | null;
          film: string | null;
          film_link: string | null;
          genres: string | null;
          minutes: number | null;
          position: number | null;
          poster_image: string | null;
          rating_of_five: number | null;
          release_year: string | null;
          status: string | null;
          watched_on: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      game_achievement_list: {
        Row: {
          achievement: string | null;
          how: string | null;
          players_pct: number | null;
          points: number | null;
          position: number | null;
          record_id: string | null;
          square_image: string | null;
        };
        ComputedFields: never;
        Relationships: [
          {
            foreignKeyName: "achievement_definitions_game_title_id_fkey";
            columns: ["record_id"];
            isOneToOne: false;
            referencedRelation: "game_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "achievement_definitions_game_title_id_fkey";
            columns: ["record_id"];
            isOneToOne: false;
            referencedRelation: "game_titles";
            referencedColumns: ["id"];
          },
        ];
      };
      game_achievements_list: {
        Row: {
          complete_pct: number | null;
          game: string | null;
          game_link: string | null;
          platform: string | null;
          position: number | null;
          poster_image: string | null;
          total: number | null;
          unlocked: number | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      game_copies: {
        Row: {
          bought_from: string | null;
          bought_on: string | null;
          hours_played: number | null;
          last_played_on: string | null;
          ownership: string | null;
          platform: string | null;
          position: number | null;
          record_id: string | null;
        };
        ComputedFields: never;
        Relationships: [
          {
            foreignKeyName: "games_game_title_id_fkey";
            columns: ["record_id"];
            isOneToOne: false;
            referencedRelation: "game_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "games_game_title_id_fkey";
            columns: ["record_id"];
            isOneToOne: false;
            referencedRelation: "game_titles";
            referencedColumns: ["id"];
          },
        ];
      };
      game_opinions_list: {
        Row: {
          game: string | null;
          game_link: string | null;
          position: number | null;
          poster_image: string | null;
          reason: string | null;
          verdict: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      game_pages: {
        Row: {
          backdrop_link: string | null;
          description: string | null;
          developer: string | null;
          developer_link: string | null;
          game: string | null;
          genre: string | null;
          id: string | null;
          metacritic: string | null;
          metacritic_link: string | null;
          poster_image: string | null;
          publisher: string | null;
          publisher_link: string | null;
          reason: string | null;
          release_year: string | null;
          verdict: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      game_prices: {
        Row: {
          discount_pct: number | null;
          full_price_nok: number | null;
          position: number | null;
          price_nok: number | null;
          record_id: string | null;
          store: string | null;
          store_link: string | null;
        };
        ComputedFields: never;
        Relationships: [
          {
            foreignKeyName: "game_wishlist_game_title_id_fkey";
            columns: ["record_id"];
            isOneToOne: false;
            referencedRelation: "game_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "game_wishlist_game_title_id_fkey";
            columns: ["record_id"];
            isOneToOne: false;
            referencedRelation: "game_titles";
            referencedColumns: ["id"];
          },
        ];
      };
      game_progress: {
        Row: {
          complete_pct: number | null;
          platform: string | null;
          position: number | null;
          profile: string | null;
          profile_link: string | null;
          record_id: string | null;
          total: number | null;
          unlocked: number | null;
        };
        ComputedFields: never;
        Relationships: [
          {
            foreignKeyName: "game_achievements_game_title_id_fkey";
            columns: ["record_id"];
            isOneToOne: false;
            referencedRelation: "game_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "game_achievements_game_title_id_fkey";
            columns: ["record_id"];
            isOneToOne: false;
            referencedRelation: "game_titles";
            referencedColumns: ["id"];
          },
        ];
      };
      game_unlocks: {
        Row: {
          achievement: string | null;
          achievement_link: string | null;
          points: number | null;
          position: number | null;
          record_id: string | null;
          unlocked_on: string | null;
        };
        ComputedFields: never;
        Relationships: [
          {
            foreignKeyName: "achievement_unlocks_game_title_id_fkey";
            columns: ["record_id"];
            isOneToOne: false;
            referencedRelation: "game_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "achievement_unlocks_game_title_id_fkey";
            columns: ["record_id"];
            isOneToOne: false;
            referencedRelation: "game_titles";
            referencedColumns: ["id"];
          },
        ];
      };
      game_wishlist_full: {
        Row: {
          added_at: string | null;
          apple_tv_support: boolean | null;
          controller_support: boolean | null;
          country: string | null;
          created_at: string | null;
          discount_pct: number | null;
          game_title_id: string | null;
          has_game_center: boolean | null;
          has_games_row: boolean | null;
          has_iap: boolean | null;
          id: string | null;
          is_coming_soon: boolean | null;
          is_free: boolean | null;
          last_checked_at: string | null;
          last_error: string | null;
          listing_id: string | null;
          normalized_title: string | null;
          notes: string | null;
          on_geforce_now: boolean | null;
          price_nok: number | null;
          priority: number | null;
          regular_price_nok: number | null;
          removed_at: string | null;
          status: string | null;
          steam_appid: string | null;
          store: string | null;
          store_item_id: string | null;
          store_url: string | null;
          title: string | null;
          updated_at: string | null;
          verdict: string | null;
        };
        ComputedFields: never;
        Relationships: [
          {
            foreignKeyName: "game_wishlist_game_title_id_fkey";
            columns: ["game_title_id"];
            isOneToOne: false;
            referencedRelation: "game_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "game_wishlist_game_title_id_fkey";
            columns: ["game_title_id"];
            isOneToOne: false;
            referencedRelation: "game_titles";
            referencedColumns: ["id"];
          },
        ];
      };
      game_wishlist_list: {
        Row: {
          discount_pct: number | null;
          game: string | null;
          game_link: string | null;
          position: number | null;
          poster_image: string | null;
          price_checked_on: string | null;
          price_nok: number | null;
          store: string | null;
          store_link: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      games_full: {
        Row: {
          account_id: string | null;
          account_service: string | null;
          account_username: string | null;
          achievements_total: number | null;
          achievements_unlocked: number | null;
          canonical_title: string | null;
          completion_pct: number | null;
          condition: string | null;
          confidence: string | null;
          created_at: string | null;
          currency: string | null;
          developer: string | null;
          external_id: string | null;
          format: string | null;
          game_title_id: string | null;
          genre: string | null;
          id: string | null;
          image_url: string | null;
          is_favourite: boolean | null;
          last_played_at: string | null;
          last_used_at: string | null;
          location: string | null;
          name: string | null;
          notes: string | null;
          order_id: string | null;
          order_ref: string | null;
          ownership_status: string | null;
          platform: string | null;
          platform_id: string | null;
          playtime_2weeks_hours: number | null;
          playtime_hours: number | null;
          price: number | null;
          price_known: boolean | null;
          product_url: string | null;
          publisher: string | null;
          purchase_date: string | null;
          quantity: number | null;
          release_year: number | null;
          retailer: string | null;
          retailer_id: string | null;
          source_date: string | null;
          source_subject: string | null;
          status: string | null;
          subcategory: string | null;
          tags: string[] | null;
          updated_at: string | null;
        };
        ComputedFields: never;
        Relationships: [
          {
            foreignKeyName: "games_account_id_fkey";
            columns: ["account_id"];
            isOneToOne: false;
            referencedRelation: "accounts";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "games_game_title_id_fkey";
            columns: ["game_title_id"];
            isOneToOne: false;
            referencedRelation: "game_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "games_game_title_id_fkey";
            columns: ["game_title_id"];
            isOneToOne: false;
            referencedRelation: "game_titles";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "games_order_ref_fkey";
            columns: ["order_ref"];
            isOneToOne: false;
            referencedRelation: "orders";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "games_platform_id_fkey";
            columns: ["platform_id"];
            isOneToOne: false;
            referencedRelation: "platforms";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "games_retailer_id_fkey";
            columns: ["retailer_id"];
            isOneToOne: false;
            referencedRelation: "retailers";
            referencedColumns: ["id"];
          },
        ];
      };
      games_library: {
        Row: {
          achievements_total: number | null;
          achievements_unlocked: number | null;
          canonical_title: string | null;
          completion_pct: number | null;
          condition: string | null;
          confidence: string | null;
          created_at: string | null;
          currency: string | null;
          developer: string | null;
          external_id: string | null;
          format: string | null;
          game_title_id: string | null;
          genre: string | null;
          id: string | null;
          image_url: string | null;
          is_favourite: boolean | null;
          last_played_at: string | null;
          last_used_at: string | null;
          location: string | null;
          name: string | null;
          notes: string | null;
          order_id: string | null;
          order_ref: string | null;
          ownership_status: string | null;
          platform: string | null;
          playtime_2weeks_hours: number | null;
          playtime_hours: number | null;
          price: number | null;
          price_known: boolean | null;
          product_url: string | null;
          publisher: string | null;
          purchase_date: string | null;
          quantity: number | null;
          release_year: number | null;
          retailer: string | null;
          source_date: string | null;
          source_subject: string | null;
          status: string | null;
          subcategory: string | null;
          tags: string[] | null;
          updated_at: string | null;
        };
        ComputedFields: never;
        Relationships: [
          {
            foreignKeyName: "games_game_title_id_fkey";
            columns: ["game_title_id"];
            isOneToOne: false;
            referencedRelation: "game_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "games_game_title_id_fkey";
            columns: ["game_title_id"];
            isOneToOne: false;
            referencedRelation: "game_titles";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "games_order_ref_fkey";
            columns: ["order_ref"];
            isOneToOne: false;
            referencedRelation: "orders";
            referencedColumns: ["id"];
          },
        ];
      };
      games_list: {
        Row: {
          achievements_pct: number | null;
          game: string | null;
          game_link: string | null;
          genre: string | null;
          hours_played: number | null;
          last_played_on: string | null;
          ownership: string | null;
          platform: string | null;
          position: number | null;
          poster_image: string | null;
          verdict: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      inventory_summary: {
        Row: {
          category: string | null;
          items: number | null;
          total_spent: number | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      latest_list: {
        Row: {
          happened_on: string | null;
          position: number | null;
          poster_image: string | null;
          title: string | null;
          title_link: string | null;
          what: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      library_summary: {
        Row: {
          books_count: number | null;
          clothing_count: number | null;
          electronics_count: number | null;
          games_count: number | null;
          media_count: number | null;
          tickets_events_count: number | null;
          travel_bookings_count: number | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      liked_videos_list: {
        Row: {
          channel: string | null;
          channel_link: string | null;
          liked_on: string | null;
          position: number | null;
          video: string | null;
          video_link: string | null;
          wide_image: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      listening_choices: {
        Row: {
          label: string | null;
          position: number | null;
          value: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      listening_periods: {
        Row: {
          period: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      listening_plays: {
        Row: {
          album_id: string | null;
          artist_id: string | null;
          played_at: string | null;
          track_id: string | null;
        };
        ComputedFields: never;
        Insert: {
          album_id?: string | null;
          artist_id?: string | null;
          played_at?: string | null;
          track_id?: string | null;
        };
        Update: {
          album_id?: string | null;
          artist_id?: string | null;
          played_at?: string | null;
          track_id?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: "listening_history_album_id_fkey";
            columns: ["album_id"];
            isOneToOne: false;
            referencedRelation: "album_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "listening_history_album_id_fkey";
            columns: ["album_id"];
            isOneToOne: false;
            referencedRelation: "albums";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "listening_history_artist_id_fkey";
            columns: ["artist_id"];
            isOneToOne: false;
            referencedRelation: "artist_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "listening_history_artist_id_fkey";
            columns: ["artist_id"];
            isOneToOne: false;
            referencedRelation: "artists";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "listening_history_track_id_fkey";
            columns: ["track_id"];
            isOneToOne: false;
            referencedRelation: "track_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "listening_history_track_id_fkey";
            columns: ["track_id"];
            isOneToOne: false;
            referencedRelation: "track_years";
            referencedColumns: ["record_id"];
          },
          {
            foreignKeyName: "listening_history_track_id_fkey";
            columns: ["track_id"];
            isOneToOne: false;
            referencedRelation: "tracks";
            referencedColumns: ["id"];
          },
        ];
      };
      podcast_episode_list: {
        Row: {
          episode: string | null;
          minutes: number | null;
          position: number | null;
          published_on: string | null;
          record_id: string | null;
          square_image: string | null;
        };
        ComputedFields: never;
        Relationships: [
          {
            foreignKeyName: "podcast_episodes_podcast_id_fkey";
            columns: ["record_id"];
            isOneToOne: false;
            referencedRelation: "podcast_library";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "podcast_episodes_podcast_id_fkey";
            columns: ["record_id"];
            isOneToOne: false;
            referencedRelation: "podcast_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "podcast_episodes_podcast_id_fkey";
            columns: ["record_id"];
            isOneToOne: false;
            referencedRelation: "podcasts";
            referencedColumns: ["id"];
          },
        ];
      };
      podcast_library: {
        Row: {
          account_id: string | null;
          apple_id: string | null;
          category_id: string | null;
          created_at: string | null;
          description: string | null;
          episode_count: number | null;
          feed_url: string | null;
          genre: string | null;
          host: string | null;
          id: string | null;
          image_url: string | null;
          is_active: boolean | null;
          last_played_at: string | null;
          listen_count: number | null;
          publisher: string | null;
          spotify_id: string | null;
          title: string | null;
          updated_at: string | null;
        };
        ComputedFields: never;
        Relationships: [
          {
            foreignKeyName: "podcasts_account_id_fkey";
            columns: ["account_id"];
            isOneToOne: false;
            referencedRelation: "accounts";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "podcasts_category_id_fkey";
            columns: ["category_id"];
            isOneToOne: false;
            referencedRelation: "categories";
            referencedColumns: ["id"];
          },
        ];
      };
      podcast_pages: {
        Row: {
          apple_podcasts: string | null;
          apple_podcasts_link: string | null;
          description: string | null;
          genre: string | null;
          id: string | null;
          podcast: string | null;
          publisher: string | null;
          spotify: string | null;
          spotify_link: string | null;
          square_image: string | null;
        };
        ComputedFields: never;
        Insert: {
          apple_podcasts?: never;
          apple_podcasts_link?: never;
          description?: string | null;
          genre?: string | null;
          id?: string | null;
          podcast?: string | null;
          publisher?: string | null;
          spotify?: never;
          spotify_link?: never;
          square_image?: string | null;
        };
        Update: {
          apple_podcasts?: never;
          apple_podcasts_link?: never;
          description?: string | null;
          genre?: string | null;
          id?: string | null;
          podcast?: string | null;
          publisher?: string | null;
          spotify?: never;
          spotify_link?: never;
          square_image?: string | null;
        };
        Relationships: [];
      };
      podcasts_list: {
        Row: {
          genre: string | null;
          podcast: string | null;
          podcast_link: string | null;
          position: number | null;
          publisher: string | null;
          square_image: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      profile_games: {
        Row: {
          complete_pct: number | null;
          game: string | null;
          game_link: string | null;
          platform: string | null;
          position: number | null;
          poster_image: string | null;
          record_id: string | null;
          total: number | null;
          unlocked: number | null;
        };
        ComputedFields: never;
        Relationships: [
          {
            foreignKeyName: "game_achievements_achievement_profile_id_fkey";
            columns: ["record_id"];
            isOneToOne: false;
            referencedRelation: "achievement_profiles";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "game_achievements_achievement_profile_id_fkey";
            columns: ["record_id"];
            isOneToOne: false;
            referencedRelation: "profile_pages";
            referencedColumns: ["id"];
          },
        ];
      };
      profile_pages: {
        Row: {
          complete_pct: number | null;
          games_completed: number | null;
          games_played: number | null;
          id: string | null;
          profile: string | null;
          service: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      recently_watched: {
        Row: {
          episode: number | null;
          id: string | null;
          image_url: string | null;
          media_type: string | null;
          movie_id: string | null;
          rating: number | null;
          review: string | null;
          season: number | null;
          source: string | null;
          title: string | null;
          tv_show_id: string | null;
          watched_at: string | null;
        };
        ComputedFields: never;
        Relationships: [
          {
            foreignKeyName: "watch_history_movie_id_fkey";
            columns: ["movie_id"];
            isOneToOne: false;
            referencedRelation: "film_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "watch_history_movie_id_fkey";
            columns: ["movie_id"];
            isOneToOne: false;
            referencedRelation: "films_by_same_director";
            referencedColumns: ["record_id"];
          },
          {
            foreignKeyName: "watch_history_movie_id_fkey";
            columns: ["movie_id"];
            isOneToOne: false;
            referencedRelation: "films_described";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "watch_history_movie_id_fkey";
            columns: ["movie_id"];
            isOneToOne: false;
            referencedRelation: "movies";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "watch_history_tv_show_id_fkey";
            columns: ["tv_show_id"];
            isOneToOne: false;
            referencedRelation: "series_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "watch_history_tv_show_id_fkey";
            columns: ["tv_show_id"];
            isOneToOne: false;
            referencedRelation: "tv_shows";
            referencedColumns: ["id"];
          },
        ];
      };
      record_pages: {
        Row: {
          name: string | null;
          tables: string[] | null;
        };
        ComputedFields: never;
        Insert: {
          name?: string | null;
          tables?: never;
        };
        Update: {
          name?: string | null;
          tables?: never;
        };
        Relationships: [];
      };
      section_choices: {
        Row: {
          position: number | null;
          slug: string | null;
          title: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      sections: {
        Row: {
          lists: string[] | null;
          position: number | null;
          slug: string | null;
          tables: string[] | null;
          title: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      series_list: {
        Row: {
          genres: string | null;
          made_by: string | null;
          position: number | null;
          poster_image: string | null;
          release_year: string | null;
          seasons: number | null;
          series: string | null;
          series_link: string | null;
          status: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      series_pages: {
        Row: {
          description: string | null;
          genres: string | null;
          id: string | null;
          made_by: string | null;
          poster_image: string | null;
          release_year: string | null;
          seasons: number | null;
          series: string | null;
          status: string | null;
        };
        ComputedFields: never;
        Insert: {
          description?: string | null;
          genres?: never;
          id?: string | null;
          made_by?: never;
          poster_image?: string | null;
          release_year?: never;
          seasons?: number | null;
          series?: string | null;
          status?: string | null;
        };
        Update: {
          description?: string | null;
          genres?: never;
          id?: string | null;
          made_by?: never;
          poster_image?: string | null;
          release_year?: never;
          seasons?: number | null;
          series?: string | null;
          status?: string | null;
        };
        Relationships: [];
      };
      source_pages: {
        Row: {
          brings: string | null;
          how_often: string | null;
          id: string | null;
          last_error: string | null;
          last_fetched_on: string | null;
          source: string | null;
          status: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      source_runs: {
        Row: {
          error: string | null;
          position: number | null;
          record_id: string | null;
          result: string | null;
          started: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      sources_list: {
        Row: {
          brings: string | null;
          how_often: string | null;
          last_fetched_on: string | null;
          position: number | null;
          source: string | null;
          source_link: string | null;
          status: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      subscription_notes: {
        Row: {
          note: string | null;
          position: number | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      subscription_pages: {
        Row: {
          billed: string | null;
          category: string | null;
          description: string | null;
          ends_on: string | null;
          id: string | null;
          paid_through: string | null;
          plan: string | null;
          price_nok: number | null;
          renews_on: string | null;
          service: string | null;
          started_on: string | null;
          status: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      subscription_totals_list: {
        Row: {
          position: number | null;
          total_per_month_nok: number | null;
          total_per_year_nok: number | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      subscription_totals_nok: {
        Row: {
          incomplete_count: number | null;
          monthly_price_nok: number | null;
          rate_quoted_on: string | null;
          subscription_count: number | null;
          yearly_price_nok: number | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      subscriptions_full: {
        Row: {
          account: string | null;
          account_id: string | null;
          account_service: string | null;
          account_username: string | null;
          auto_renew: boolean | null;
          billing_period: string | null;
          category: string | null;
          created_at: string | null;
          currency: string | null;
          end_date: string | null;
          first_seen: string | null;
          id: string | null;
          last_seen: string | null;
          notes: string | null;
          plan: string | null;
          price: number | null;
          provider: string | null;
          renewal_count: number | null;
          renewal_date: string | null;
          service: string | null;
          source: string | null;
          start_date: string | null;
          status: string | null;
          store: string | null;
          updated_at: string | null;
        };
        ComputedFields: never;
        Relationships: [
          {
            foreignKeyName: "subscriptions_account_id_fkey";
            columns: ["account_id"];
            isOneToOne: false;
            referencedRelation: "accounts";
            referencedColumns: ["id"];
          },
        ];
      };
      subscriptions_list: {
        Row: {
          billed: string | null;
          plan: string | null;
          position: number | null;
          price_nok: number | null;
          renews_on: string | null;
          service: string | null;
          service_link: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      subscriptions_nok: {
        Row: {
          account_id: string | null;
          billing_period: string | null;
          category_id: string | null;
          currency: string | null;
          id: string | null;
          plan: string | null;
          price: number | null;
          price_nok: number | null;
          provider: string | null;
          rate_quoted_on: string | null;
          renewal_date: string | null;
          service: string | null;
          status: string | null;
        };
        ComputedFields: never;
        Relationships: [
          {
            foreignKeyName: "subscriptions_account_id_fkey";
            columns: ["account_id"];
            isOneToOne: false;
            referencedRelation: "accounts";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "subscriptions_category_id_fkey";
            columns: ["category_id"];
            isOneToOne: false;
            referencedRelation: "categories";
            referencedColumns: ["id"];
          },
        ];
      };
      suggested_channels_list: {
        Row: {
          category: string | null;
          channel: string | null;
          channel_link: string | null;
          position: number | null;
          square_image: string | null;
          subscribers: number | null;
          why: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      top_artists: {
        Row: {
          id: string | null;
          image_url: string | null;
          last_played_at: string | null;
          name: string | null;
          play_count: number | null;
          total_ms_played: number | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      top_artists_by_period: {
        Row: {
          artist: string | null;
          artist_id: string | null;
          period: string | null;
          play_count: number | null;
          position: number | null;
        };
        ComputedFields: never;
        Relationships: [
          {
            foreignKeyName: "artist_rankings_artist_id_fkey";
            columns: ["artist_id"];
            isOneToOne: false;
            referencedRelation: "artist_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "artist_rankings_artist_id_fkey";
            columns: ["artist_id"];
            isOneToOne: false;
            referencedRelation: "artists";
            referencedColumns: ["id"];
          },
        ];
      };
      top_artists_list: {
        Row: {
          artist: string | null;
          artist_link: string | null;
          choice: string | null;
          plays: number | null;
          position: number | null;
          square_image: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      top_tracks: {
        Row: {
          album_id: string | null;
          album_title: string | null;
          artist_id: string | null;
          artist_name: string | null;
          id: string | null;
          image_url: string | null;
          last_played_at: string | null;
          play_count: number | null;
          title: string | null;
          total_ms_played: number | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      top_tracks_by_period: {
        Row: {
          artist: string | null;
          artist_id: string | null;
          period: string | null;
          play_count: number | null;
          position: number | null;
          title: string | null;
          track_id: string | null;
        };
        ComputedFields: never;
        Relationships: [
          {
            foreignKeyName: "track_rankings_artist_id_fkey";
            columns: ["artist_id"];
            isOneToOne: false;
            referencedRelation: "artist_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "track_rankings_artist_id_fkey";
            columns: ["artist_id"];
            isOneToOne: false;
            referencedRelation: "artists";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "track_rankings_track_id_fkey";
            columns: ["track_id"];
            isOneToOne: false;
            referencedRelation: "track_pages";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "track_rankings_track_id_fkey";
            columns: ["track_id"];
            isOneToOne: false;
            referencedRelation: "track_years";
            referencedColumns: ["record_id"];
          },
          {
            foreignKeyName: "track_rankings_track_id_fkey";
            columns: ["track_id"];
            isOneToOne: false;
            referencedRelation: "tracks";
            referencedColumns: ["id"];
          },
        ];
      };
      top_tracks_list: {
        Row: {
          artist: string | null;
          artist_link: string | null;
          choice: string | null;
          plays: number | null;
          position: number | null;
          square_image: string | null;
          track: string | null;
          track_link: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      track_pages: {
        Row: {
          album: string | null;
          album_link: string | null;
          artist: string | null;
          artist_link: string | null;
          first_played_on: string | null;
          id: string | null;
          last_played_on: string | null;
          length: string | null;
          plays: number | null;
          square_image: string | null;
          track: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      track_years: {
        Row: {
          played_year: string | null;
          plays: number | null;
          position: number | null;
          record_id: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      upcoming_events: {
        Row: {
          account_id: string | null;
          city: string | null;
          created_at: string | null;
          currency: string | null;
          event_date: string | null;
          event_type: string | null;
          id: string | null;
          notes: string | null;
          order_id: string | null;
          order_ref: string | null;
          price: number | null;
          quantity: number | null;
          retailer: string | null;
          retailer_id: string | null;
          source: string | null;
          status: string | null;
          title: string | null;
          updated_at: string | null;
          venue: string | null;
        };
        ComputedFields: never;
        Insert: {
          account_id?: string | null;
          city?: string | null;
          created_at?: string | null;
          currency?: string | null;
          event_date?: string | null;
          event_type?: string | null;
          id?: string | null;
          notes?: string | null;
          order_id?: string | null;
          order_ref?: string | null;
          price?: number | null;
          quantity?: number | null;
          retailer?: string | null;
          retailer_id?: string | null;
          source?: string | null;
          status?: string | null;
          title?: string | null;
          updated_at?: string | null;
          venue?: string | null;
        };
        Update: {
          account_id?: string | null;
          city?: string | null;
          created_at?: string | null;
          currency?: string | null;
          event_date?: string | null;
          event_type?: string | null;
          id?: string | null;
          notes?: string | null;
          order_id?: string | null;
          order_ref?: string | null;
          price?: number | null;
          quantity?: number | null;
          retailer?: string | null;
          retailer_id?: string | null;
          source?: string | null;
          status?: string | null;
          title?: string | null;
          updated_at?: string | null;
          venue?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: "tickets_events_account_id_fkey";
            columns: ["account_id"];
            isOneToOne: false;
            referencedRelation: "accounts";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "tickets_events_order_id_fkey";
            columns: ["order_id"];
            isOneToOne: false;
            referencedRelation: "orders";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "tickets_events_retailer_id_fkey";
            columns: ["retailer_id"];
            isOneToOne: false;
            referencedRelation: "retailers";
            referencedColumns: ["id"];
          },
        ];
      };
      updates: {
        Row: {
          happened_at: string | null;
          id: string | null;
          images: string[] | null;
          is_urgent: boolean | null;
          square_image: string | null;
          title: string | null;
          title_link: string | null;
          what: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      updates_list: {
        Row: {
          images: string[] | null;
          noticed_on: string | null;
          position: number | null;
          square_image: string | null;
          title: string | null;
          title_link: string | null;
          what: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      videos_list: {
        Row: {
          channel: string | null;
          channel_link: string | null;
          minutes: number | null;
          position: number | null;
          published_on: string | null;
          video: string | null;
          video_link: string | null;
          views: number | null;
          wide_image: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      videos_notes: {
        Row: {
          note: string | null;
          position: number | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      wardrobe: {
        Row: {
          brand: string | null;
          colour: string | null;
          condition: string | null;
          confidence: string | null;
          created_at: string | null;
          currency: string | null;
          external_id: string | null;
          fit: string | null;
          id: string | null;
          image_url: string | null;
          is_favourite: boolean | null;
          last_used_at: string | null;
          location: string | null;
          material: string | null;
          name: string | null;
          notes: string | null;
          order_id: string | null;
          order_ref: string | null;
          price: number | null;
          price_known: boolean | null;
          product_url: string | null;
          purchase_date: string | null;
          quantity: number | null;
          retailer: string | null;
          season: string | null;
          size: string | null;
          source_date: string | null;
          source_subject: string | null;
          status: string | null;
          subcategory: string | null;
          tags: string[] | null;
          times_worn: number | null;
          updated_at: string | null;
          wear_count_source: string | null;
        };
        ComputedFields: never;
        Insert: {
          brand?: string | null;
          colour?: string | null;
          condition?: string | null;
          confidence?: string | null;
          created_at?: string | null;
          currency?: string | null;
          external_id?: string | null;
          fit?: string | null;
          id?: string | null;
          image_url?: string | null;
          is_favourite?: boolean | null;
          last_used_at?: string | null;
          location?: string | null;
          material?: string | null;
          name?: string | null;
          notes?: string | null;
          order_id?: string | null;
          order_ref?: string | null;
          price?: number | null;
          price_known?: boolean | null;
          product_url?: string | null;
          purchase_date?: string | null;
          quantity?: number | null;
          retailer?: string | null;
          season?: string | null;
          size?: string | null;
          source_date?: string | null;
          source_subject?: string | null;
          status?: string | null;
          subcategory?: string | null;
          tags?: string[] | null;
          times_worn?: number | null;
          updated_at?: string | null;
          wear_count_source?: string | null;
        };
        Update: {
          brand?: string | null;
          colour?: string | null;
          condition?: string | null;
          confidence?: string | null;
          created_at?: string | null;
          currency?: string | null;
          external_id?: string | null;
          fit?: string | null;
          id?: string | null;
          image_url?: string | null;
          is_favourite?: boolean | null;
          last_used_at?: string | null;
          location?: string | null;
          material?: string | null;
          name?: string | null;
          notes?: string | null;
          order_id?: string | null;
          order_ref?: string | null;
          price?: number | null;
          price_known?: boolean | null;
          product_url?: string | null;
          purchase_date?: string | null;
          quantity?: number | null;
          retailer?: string | null;
          season?: string | null;
          size?: string | null;
          source_date?: string | null;
          source_subject?: string | null;
          status?: string | null;
          subcategory?: string | null;
          tags?: string[] | null;
          times_worn?: number | null;
          updated_at?: string | null;
          wear_count_source?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: "clothing_items_order_ref_fkey";
            columns: ["order_ref"];
            isOneToOne: false;
            referencedRelation: "orders";
            referencedColumns: ["id"];
          },
        ];
      };
      wardrobe_usage: {
        Row: {
          brand: string | null;
          colour: string | null;
          cost_per_wear: number | null;
          currency: string | null;
          days_since_last_worn: number | null;
          id: string | null;
          last_worn_date: string | null;
          material: string | null;
          name: string | null;
          never_worn: boolean | null;
          price: number | null;
          purchase_date: string | null;
          recorded_times_worn: number | null;
          season: string | null;
          size: string | null;
          subcategory: string | null;
          wear_count: number | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      watched_list: {
        Row: {
          position: number | null;
          poster_image: string | null;
          rating_of_five: number | null;
          release_year: string | null;
          review: string | null;
          title: string | null;
          title_link: string | null;
          watched_on: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      watchlist_list: {
        Row: {
          made_by: string | null;
          minutes: number | null;
          position: number | null;
          poster_image: string | null;
          release_year: string | null;
          title: string | null;
          title_link: string | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      youtube_channels_overview: {
        Row: {
          category: string | null;
          channel_id: string | null;
          country: string | null;
          handle: string | null;
          id: string | null;
          is_subscribed: boolean | null;
          last_synced_at: string | null;
          latest_video_published_at: string | null;
          recommendation_outcome: string | null;
          recommendation_reason: string | null;
          recommended_at: string | null;
          relationship_status: string | null;
          stored_video_count: number | null;
          subscriber_count: number | null;
          title: string | null;
          url: string | null;
          video_count: number | null;
          view_count: number | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
      youtube_recent_uploads: {
        Row: {
          category: string | null;
          channel_title: string | null;
          channel_uuid: string | null;
          content_type: string | null;
          duration_sec: number | null;
          handle: string | null;
          id: string | null;
          like_count: number | null;
          published_at: string | null;
          published_at_precision: string | null;
          published_time_text: string | null;
          relationship_status: string | null;
          title: string | null;
          url: string | null;
          video_id: string | null;
          view_count: number | null;
        };
        ComputedFields: never;
        Relationships: [];
      };
    };
    Functions: {
      apply_metadata_ingest_record: {
        Args: {
          p_entity_id: string;
          p_entity_type: string;
          p_patch: Json;
          p_raw_payload: Json;
          p_source: string;
          p_source_url?: string;
        };
        Returns: boolean;
      };
      begin_sign_in: {
        Args: { provider: string; return_to: string };
        Returns: {
          code_challenge: string;
          state: string;
        }[];
      };
      claim_sync_jobs: {
        Args: { p_lease_seconds?: number; p_limit?: number };
        Returns: Json;
      };
      claim_tmdb_enrichment_batch: {
        Args: { p_limit?: number };
        Returns: {
          attempts: number;
          id: number;
          movie_id: string;
          tmdb_id: number;
        }[];
      };
      collect_exchange_rates: {
        Args: Record<PropertyKey, never>;
        Returns: number;
      };
      consume_spotify_oauth_state: {
        Args: { p_state: string };
        Returns: {
          code_verifier: string;
        }[];
      };
      dashboard_overview: {
        Args: Record<PropertyKey, never>;
        Returns: {
          accounts: number;
          competitions: number;
          exceptions: number;
          games: number;
          recent_activity: Json;
          streaming: number;
          subscriptions: number;
        }[];
      };
      decide_gmail_review: {
        Args: {
          p_approved_type?: string;
          p_decision: string;
          p_inbox_id: string;
          p_note?: string;
        };
        Returns: {
          approved_type: string;
          classification: string;
          confidence: number;
          decision: string;
          inbox_id: string;
          rationale: string;
          received_at: string;
          sender: string;
          subject: string;
        }[];
      };
      disconnect_service: { Args: { service_key: string }; Returns: undefined };
      enqueue_metadata_ingest_job: {
        Args: {
          p_idempotency_key?: string;
          p_payload?: Json;
          p_source: string;
        };
        Returns: string;
      };
      enqueue_sync_job: {
        Args: {
          p_entity_type: string;
          p_idempotency_key?: string;
          p_max_attempts?: number;
          p_operation?: string;
          p_payload?: Json;
          p_priority?: number;
          p_scheduled_at?: string;
          p_source_key: string;
        };
        Returns: string;
      };
      fail_sync_job: {
        Args: {
          p_error: string;
          p_job_id: string;
          p_lease_token: string;
          p_retryable?: boolean;
        };
        Returns: string;
      };
      failing_imports: {
        Args: Record<PropertyKey, never>;
        Returns: {
          failed_since: string;
          name: string;
          source_key: string;
        }[];
      };
      fetch_service: { Args: { service_key: string }; Returns: undefined };
      finish_import: {
        Args: {
          changed: number;
          problem?: string;
          run_id: string;
          seen: number;
        };
        Returns: undefined;
      };
      finish_sync_job: {
        Args: { p_job_id: string; p_lease_token: string; p_result?: Json };
        Returns: boolean;
      };
      get_gmail_refresh_token: {
        Args: Record<PropertyKey, never>;
        Returns: string;
      };
      get_metadata_ingest_secrets: {
        Args: Record<PropertyKey, never>;
        Returns: Json;
      };
      get_spotify_oauth_client_id: {
        Args: Record<PropertyKey, never>;
        Returns: string;
      };
      get_spotify_refresh_token: {
        Args: Record<PropertyKey, never>;
        Returns: string;
      };
      get_spotify_sync_state: {
        Args: Record<PropertyKey, never>;
        Returns: Json;
      };
      gmail_sync_context: { Args: Record<PropertyKey, never>; Returns: Json };
      gmail_sync_set_state: {
        Args: {
          p_clear_import_page_token?: boolean;
          p_error: string;
          p_history_id: string;
          p_import_page_token?: string;
          p_import_status?: string;
          p_last_full?: boolean;
          p_last_incremental?: boolean;
          p_status: string;
        };
        Returns: undefined;
      };
      has_rows: { Args: { view_name: string }; Returns: boolean };
      import_health: {
        Args: Record<PropertyKey, never>;
        Returns: {
          cadence: string;
          credential_status: string;
          enabled: boolean;
          failed_jobs_7d: number;
          health_status: string;
          last_error: string;
          last_succeeded_at: string;
          latest_job_status: string;
          name: string;
          queued_jobs: number;
          running_jobs: number;
          seconds_since_success: number;
          source_key: string;
        }[];
      };
      import_playtime: { Args: { items: Json }; Returns: number };
      import_reading: { Args: { items: Json }; Returns: number };
      import_runs: {
        Args: Record<PropertyKey, never>;
        Returns: {
          error: string;
          id: string;
          source_id: string;
          started_at: string;
          status: string;
        }[];
      };
      import_sources: {
        Args: Record<PropertyKey, never>;
        Returns: {
          brings: string;
          how_often: string;
          id: string;
          is_on: boolean;
          last_error: string;
          last_fetched_at: string;
          name: string;
          source_key: string;
        }[];
      };
      import_watched: {
        Args: { items: Json; source_name: string };
        Returns: number;
      };
      import_youtube: {
        Args: { channels: Json; likes: Json; own_playlists: Json };
        Returns: number;
      };
      inventory_tables: {
        Args: Record<PropertyKey, never>;
        Returns: {
          kind: string;
          row_count: number;
          table_name: string;
        }[];
      };
      is_hidden: { Args: { section_slug: string }; Returns: boolean };
      is_owner: { Args: Record<PropertyKey, never>; Returns: boolean };
      list_columns: { Args: { view_name: string }; Returns: Json };
      list_picture: { Args: { view_name: string }; Returns: string };
      persist_spotify_recent_plays: {
        Args: { p_account_id: string; p_items: Json };
        Returns: Json;
      };
      read_connections: { Args: Record<PropertyKey, never>; Returns: Json };
      read_list: {
        Args: {
          at_most?: number;
          chosen?: string;
          list_title: string;
          section_slug: string;
        };
        Returns: Json;
      };
      read_record: { Args: { id: string; type_name: string }; Returns: Json };
      read_shelves: { Args: { section_slug: string }; Returns: Json };
      record_external_event: {
        Args: {
          p_event_type: string;
          p_external_id: string;
          p_lifecycle_status: string;
          p_payload: Json;
          p_provider: string;
          p_source_updated_at: string;
        };
        Returns: Json;
      };
      record_extras: {
        Args: { type_name: string; wanted: string };
        Returns: Json;
      };
      record_itunes_podcast_sync: {
        Args: { p_error?: string; p_started: boolean };
        Returns: undefined;
      };
      record_metadata_observations: {
        Args: {
          p_confidence?: number;
          p_entity_id: string;
          p_entity_type: string;
          p_external_id?: string;
          p_external_id_type?: string;
          p_fields: Json;
          p_raw_payload?: Json;
          p_source: string;
          p_source_record_id: string;
          p_source_url: string;
        };
        Returns: number;
      };
      request_exchange_rates: {
        Args: Record<PropertyKey, never>;
        Returns: number;
      };
      review_gmail_queue: {
        Args: {
          p_limit?: number;
          p_offset?: number;
          p_search?: string;
          p_status?: string;
        };
        Returns: {
          approved_type: string;
          classification: string;
          confidence: number;
          decision: string;
          has_more: boolean;
          inbox_id: string;
          rationale: string;
          received_at: string;
          sender: string;
          subject: string;
          total_count: number;
        }[];
      };
      save_connection: {
        Args: { details?: Json; secret: string; service_key: string };
        Returns: undefined;
      };
      save_service_key: {
        Args: { new_key: string; service_key: string };
        Returns: undefined;
      };
      save_trakt_app: { Args: { client_id: string }; Returns: undefined };
      services: {
        Args: Record<PropertyKey, never>;
        Returns: {
          asks_for_key: boolean;
          brings: string;
          can_fetch: boolean;
          can_switch: boolean;
          connected_as: string;
          is_connected: boolean;
          is_on: boolean;
          key_page: string;
          last_error: string;
          last_fetched_at: string;
          medium: string;
          name: string;
          needs_app: boolean;
          signs_in_with: string;
          source_id: string;
          source_key: string;
          status: string;
        }[];
      };
      set_gmail_refresh_token: {
        Args: { p_token: string };
        Returns: undefined;
      };
      set_spotify_credential_ready: {
        Args: Record<PropertyKey, never>;
        Returns: undefined;
      };
      set_spotify_sync_state: {
        Args: { p_config?: Json; p_error?: string };
        Returns: undefined;
      };
      small_image: { Args: { address: string }; Returns: string };
      start_import: { Args: { service_key: string }; Returns: string };
      store_spotify_refresh_token: {
        Args: { p_refresh_token: string };
        Returns: undefined;
      };
      switch_service: {
        Args: { service_key: string; turn_on: boolean };
        Returns: undefined;
      };
      sync_letterboxd_watchlist: {
        Args: { p_account_id: string; p_expected_total: number; p_items: Json };
        Returns: Json;
      };
      table_rows: {
        Args: {
          p_limit?: number;
          p_offset?: number;
          p_search?: string;
          p_table: string;
        };
        Returns: Json;
      };
      take_sign_in: {
        Args: { wanted_state: string };
        Returns: {
          code_verifier: string;
          provider: string;
          return_to: string;
        }[];
      };
      text_array_elements_clean: { Args: { arr: string[] }; Returns: boolean };
      tmdb_apply_enrichment: {
        Args: {
          p_fields: Json;
          p_match_method: string;
          p_movie_id: string;
          p_tmdb_id: number;
        };
        Returns: undefined;
      };
      tmdb_queue_count: { Args: Record<PropertyKey, never>; Returns: number };
      tmdb_queue_update: {
        Args: {
          p_detail?: string;
          p_id: number;
          p_match_method?: string;
          p_next_attempt_at?: string;
          p_payload?: Json;
          p_status: string;
          p_tmdb_id?: number;
        };
        Returns: undefined;
      };
      upsert_metadata_achievement_definitions: {
        Args: {
          p_achievements: Json;
          p_game_title_id: string;
          p_platform: string;
          p_source: string;
        };
        Returns: number;
      };
      upsert_podcast_episodes_batch: {
        Args: { p_episodes: Json; p_podcast_id: string };
        Returns: number;
      };
      watched_tables: { Args: { view_names: string[] }; Returns: string[] };
    };
    Enums: {
      [_ in never]: never;
    };
    CompositeTypes: {
      [_ in never]: never;
    };
  };
};

type DatabaseWithoutInternals = Omit<Database, "__InternalSupabase">;

type DefaultSchema = DatabaseWithoutInternals[Extract<
  keyof Database,
  "public"
>];

export type Tables<
  DefaultSchemaTableNameOrOptions extends
    | keyof (DefaultSchema["Tables"] & DefaultSchema["Views"])
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
  }
    ? keyof (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
        DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals;
}
  ? (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
      DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])[TableName] extends {
      Row: infer R;
    }
    ? R
    : never
  : DefaultSchemaTableNameOrOptions extends keyof (DefaultSchema["Tables"] &
        DefaultSchema["Views"])
    ? (DefaultSchema["Tables"] &
        DefaultSchema["Views"])[DefaultSchemaTableNameOrOptions] extends {
        Row: infer R;
      }
      ? R
      : never
    : never;

export type TablesInsert<
  DefaultSchemaTableNameOrOptions extends
    keyof DefaultSchema["Tables"] | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals;
}
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Insert: infer I;
    }
    ? I
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
    ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
        Insert: infer I;
      }
      ? I
      : never
    : never;

export type TablesUpdate<
  DefaultSchemaTableNameOrOptions extends
    keyof DefaultSchema["Tables"] | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals;
}
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Update: infer U;
    }
    ? U
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
    ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
        Update: infer U;
      }
      ? U
      : never
    : never;

export type Enums<
  DefaultSchemaEnumNameOrOptions extends
    keyof DefaultSchema["Enums"] | { schema: keyof DatabaseWithoutInternals },
  EnumName extends (DefaultSchemaEnumNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"]
    : never) = never,
> = DefaultSchemaEnumNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals;
}
  ? DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"][EnumName]
  : DefaultSchemaEnumNameOrOptions extends keyof DefaultSchema["Enums"]
    ? DefaultSchema["Enums"][DefaultSchemaEnumNameOrOptions]
    : never;

export type CompositeTypes<
  PublicCompositeTypeNameOrOptions extends
    | keyof DefaultSchema["CompositeTypes"]
    | { schema: keyof DatabaseWithoutInternals },
  CompositeTypeName extends (PublicCompositeTypeNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
  }
    ? keyof DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"]
    : never) = never,
> = PublicCompositeTypeNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals;
}
  ? DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"][CompositeTypeName]
  : PublicCompositeTypeNameOrOptions extends keyof DefaultSchema["CompositeTypes"]
    ? DefaultSchema["CompositeTypes"][PublicCompositeTypeNameOrOptions]
    : never;

export const Constants = {
  public: {
    Enums: {},
  },
} as const;
