# frozen_string_literal: true

module RuboCop
  module Cop
    module Asjer
      # Checks the layout of a module whose methods are all private.
      #
      # When a module only has private methods, mark it `private` at the top, add a blank
      # line after it and do not indent the methods. Classes, and modules that also have
      # public methods, keep their methods indented under `private`
      # (`Layout/IndentationConsistency` with `indented_internal_methods`). Methods in a
      # `class_methods do` block are public class methods, so such a concern is not
      # private-only either.
      #
      # @example
      #   # bad
      #   module Answers
      #     private
      #       def replay(body)
      #         body
      #       end
      #   end
      #
      #   # good
      #   module Answers
      #     private
      #
      #     def replay(body)
      #       body
      #     end
      #   end
      #
      class PrivateOnlyModuleLayout < Base
        extend AutoCorrector
        include RangeHelp

        INDENT_MSG = 'Do not indent methods under `private` in a module with only private methods.'
        BLANK_LINE_MSG = 'Add a blank line after `private` in a module with only private methods.'

        def on_module(node)
          statements = body_statements(node)
          modifier_index = statements.index { |statement| bare_private?(statement) }
          return unless modifier_index

          before = statements.first(modifier_index)
          after = statements.drop(modifier_index + 1)
          return if before.any? { |statement| public_methods?(statement) }
          return unless after.any?(&:def_type?)

          check_layout(statements[modifier_index], after)
        end

        private

        def body_statements(node)
          body = node.body
          if body.nil?
            []
          elsif body.begin_type?
            body.children
          else
            [body]
          end
        end

        def public_methods?(statement)
          statement.def_type? || statement.defs_type? || class_methods_block?(statement)
        end

        def class_methods_block?(statement)
          statement.block_type? && statement.method?(:class_methods) && !statement.receiver
        end

        def bare_private?(node)
          node.send_type? && node.method?(:private) && !node.receiver && !node.arguments?
        end

        def check_layout(modifier, methods)
          if indented?(modifier, methods)
            add_indentation_offenses(modifier, methods)
          elsif !blank_line_after?(modifier)
            add_offense(modifier, message: BLANK_LINE_MSG) { |corrector| corrector.insert_after(modifier, "\n") }
          end
        end

        # One offense per module, on its first method: one correction fixes them all.
        def add_indentation_offenses(modifier, methods)
          add_offense(signature(methods.find(&:def_type?)), message: INDENT_MSG) do |corrector|
            fix_layout(corrector, modifier, methods)
          end
        end

        # `def name(arguments)`, without the body.
        def signature(method)
          ending = method.arguments? ? method.arguments.source_range : method.loc.name
          method.loc.keyword.join(ending)
        end

        def indented?(modifier, methods)
          methods.any? { |method| method.def_type? && method.loc.column > modifier.loc.column }
        end

        def blank_line_after?(modifier)
          processed_source.lines[modifier.last_line]&.strip&.empty?
        end

        # Dedent every line from the first method to
        # the last by the extra indentation, then add the blank line. Heredoc bodies keep
        # their text; only lines that start with the extra indentation are changed.
        def fix_layout(corrector, modifier, methods)
          extra = methods.find(&:def_type?).loc.column - modifier.loc.column
          dedent_lines(corrector, first_line(methods), methods.last.last_line, extra, heredoc_lines(methods))
          corrector.insert_after(modifier, "\n") unless blank_line_after?(modifier)
        end

        # Comments above the first method move with it.
        def first_line(methods)
          first = methods.first.first_line
          comment = processed_source.ast_with_comments[methods.first].first
          comment ? [comment.loc.line, first].min : first
        end

        def heredoc_lines(methods)
          methods.flat_map do |method|
            method.each_node(:str, :dstr, :xstr).select(&:heredoc?).flat_map do |heredoc|
              (heredoc.loc.heredoc_body.line..heredoc.loc.heredoc_end.line).to_a
            end
          end
        end

        def dedent_lines(corrector, from, to, extra, skipped)
          (from..to).each do |line_number|
            next if skipped.include?(line_number)

            line = processed_source.lines[line_number - 1]
            next unless line.start_with?(' ' * extra)

            start = processed_source.buffer.line_range(line_number).begin_pos
            corrector.remove(range_between(start, start + extra))
          end
        end
      end
    end
  end
end
