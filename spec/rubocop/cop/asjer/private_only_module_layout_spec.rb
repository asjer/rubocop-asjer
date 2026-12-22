# frozen_string_literal: true

RSpec.describe RuboCop::Cop::Asjer::PrivateOnlyModuleLayout, :config do
  let(:config) { RuboCop::Config.new }

  it 'registers an offense and autocorrects indented methods in a private-only module' do
    expect_offense(<<~RUBY)
      module Answers
        private
          def render_error(error)
          ^^^^^^^^^^^^^^^^^^^^^^^ Asjer/PrivateOnlyModuleLayout: Do not indent methods under `private` in a module with only private methods.
            render json: error
          end

          # Kept for a retry.
          def replay(body)
            body
          end
      end
    RUBY

    expect_correction(<<~RUBY)
      module Answers
        private

        def render_error(error)
          render json: error
        end

        # Kept for a retry.
        def replay(body)
          body
        end
      end
    RUBY
  end

  it 'registers an offense and autocorrects a missing blank line after `private`' do
    expect_offense(<<~RUBY)
      module Answers
        private
        ^^^^^^^ Asjer/PrivateOnlyModuleLayout: Add a blank line after `private` in a module with only private methods.
        def replay(body)
          body
        end
      end
    RUBY

    expect_correction(<<~RUBY)
      module Answers
        private

        def replay(body)
          body
        end
      end
    RUBY
  end

  it 'checks a concern with an included block before `private`' do
    expect_offense(<<~RUBY)
      module ManagerContext
        extend ActiveSupport::Concern

        included do
          before_action :set_booking
        end

        private
          def set_booking
          ^^^^^^^^^^^^^^^ Asjer/PrivateOnlyModuleLayout: Do not indent methods under `private` in a module with only private methods.
            @booking = Booking.find(params[:id])
          end
      end
    RUBY

    expect_correction(<<~RUBY)
      module ManagerContext
        extend ActiveSupport::Concern

        included do
          before_action :set_booking
        end

        private

        def set_booking
          @booking = Booking.find(params[:id])
        end
      end
    RUBY
  end

  it 'leaves heredoc contents alone when dedenting' do
    expect_offense(<<~RUBY)
      module Messages
        private
          def message
          ^^^^^^^^^^^ Asjer/PrivateOnlyModuleLayout: Do not indent methods under `private` in a module with only private methods.
            <<-TEXT
              keep this
            TEXT
          end
      end
    RUBY

    expect_correction(<<~RUBY)
      module Messages
        private

        def message
          <<-TEXT
              keep this
            TEXT
        end
      end
    RUBY
  end

  it 'accepts the STYLE.md layout' do
    expect_no_offenses(<<~RUBY)
      module Answers
        private

        def replay(body)
          body
        end
      end
    RUBY
  end

  it 'accepts indented private methods in a module that also has public methods' do
    expect_no_offenses(<<~RUBY)
      module Refundable
        def refund
          refund_now
        end

        private
          def refund_now
            true
          end
      end
    RUBY
  end

  it 'accepts indented private methods in a concern with class methods' do
    expect_no_offenses(<<~RUBY)
      module CliChanges
        extend ActiveSupport::Concern

        class_methods do
          def allow_cli_change(*actions)
            actions
          end
        end

        private
          def cli_change_kind
            :ordinary
          end
      end
    RUBY
  end

  it 'accepts indented private methods in a class' do
    expect_no_offenses(<<~RUBY)
      class Answers
        private
          def replay(body)
            body
          end
      end
    RUBY
  end

  it 'ignores `private` with arguments and modules without methods' do
    expect_no_offenses(<<~RUBY)
      module Answers
        private def replay(body)
          body
        end
      end

      module Constants
        private

        LIMIT = 10
      end
    RUBY
  end
end
