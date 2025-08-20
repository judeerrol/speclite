module SpecLite
  @examples = []

  class << self
    attr_reader :examples

    def run!
      failures = 0
      print "Running #{examples.size} example(s): "
      examples.each do |ex|
        begin
          ex.run
          print "."
        rescue => e
          failures += 1
          print "F"
          ex.fail_with(e)
        end
      end
      puts
      if failures > 0
        puts "\nFailures:\n"
        examples.each_with_index do |ex, i|
          next unless ex.failure
          puts "#{i+1} #{ex.full_name}"
          puts "   #{ex.failure.class}: #{ex.failure.message}"
          bt = ex.failure.backtrace || []
          puts "   #{bt.first}"
          puts
        end
      end
      puts "#{examples.size - failures} passed, #{failures} failed"
      exit(failures > 0 ? 1 : 0)
    end
  end

  class Example
    attr_reader :group, :description, :blk, :failure

    def initialize(group, description, blk)
      @group, @description, @blk = group, description, blk
      @failure = nil
    end

    def full_name
      "#{group.description} #{description}"
    end

    def run
      ctx = group.build_context
      group.run_before(ctx)
      ctx.instance_exec(&blk)
      group.run_after(ctx)
    end

    def fail_with(e)
      @failure = e
    end
  end

  class ExampleGroup
    attr_reader :description, :before_hooks, :after_hooks, :examples

    def initialize(description, &block)
      @description = description
      @before_hooks = []
      @after_hooks = []
      @examples = []
      instance_eval(&block) if block
    end

    def helper(name, &blk)
      mod = (@_helper_mod ||= Module.new)
      mod.module_eval do
        define_method(name, &blk)
      end

      # Ensure each context gains the helpers
      define_singleton_method(:build_context) do
        ctx = Object.new
        ctx.extend(mod)
        ctx
      end
    end

    # DSL entry points
    def it (desc, &blk)
      ex = Example.new(self, desc, blk)
      @examples << ex
      SpecLite.examples << ex
    end

    def before(&blk)
      @before_hooks << blk
    end

    def after(&blk)
      @after_hooks << blk
    end

    # Build a fresh context per example (place to put helpers)
    def build_context
      Object.new
    end

    def run_before(ctx)
      @before_hooks.each { |b| ctx.instance_exec(&b) }
    end

    def run_after(ctx)
      @after_hooks.each { |b| ctx.instance_exec(&b) }
    end
  end

  class Expectation
    def initialize(actual)
      @actual = actual
    end

    def to(matcher)
      unless matcher.matches?(@actual)
        raise "Expected #{matcher.failure_message}"
      end
      true
    end

    def to_not(matcher)
      if matcher.matches?(@actual)
        raise "Expected NOT #{matcher.negative_failure_message}"
      end
      true
    end
  end

  module Matchers
    class Eq
      def initialize(expected)
        @expected = expected
      end

      def matches?(actual)
        @actual = actual
        @actual == @expected
      end

      def failure_message
        "#{@actual.inspect} to equal #{@expected.inspect}"
      end

      def negative_failure_message
        "#{@actual.inspect} to NOT equal #{@expected.inspect}"
      end
    end

    class BeTruthy
      def matches?(actual)
        @actual = actual
        !!@actual
      end

      def failure_message
        "#{@actual.inspect} to be truthy"
      end

      def negative_failure_message
        "#{@actual.inspect} to be falsy"
      end
    end

    class RaiseError
      def initialize(klass=nil)
        @klass = klass
      end

      def matches?(proc_like)
        begin
          proc_like.call
        rescue => e
          @rescued = e
          return @klass ? e.is_a?(@klass) : true
        end
        @rescued = nil
        false
      end

      def failure_message
        if @rescued
          "block to raise #{@klass || 'an error'}, got #{@rescued.class}"
        else
          "block to raise #{@klass || 'an error'}, but nothing was raised"
        end
      end

      def negative_failure_message
        "block to NOT raise #{@klass || 'an error'}"
      end
    end
  end

  # Top-level class methods
  def self.describe(desc, &blk)
    ExampleGroup.new(desc, &blk)
  end

  def self.expect(actual)
    Expectation.new(actual)
  end

  def self.eq(x)
    Matchers::Eq.new(x)
  end

  def self.be_truthy
    Matchers::BeTruthy.new
  end

  def self.raise_error(k=nil)
    Matchers::RaiseError.new(k)
  end
end

def describe(desc, &blk)
  SpecLite.describe(desc, &blk)
end

def expect(actual)
  SpecLite.expect(actual)
end

def eq(x)
  SpecLite.eq(x)
end

def be_truthy
  SpecLite.be_truthy
end

def raise_error(k=nil)
  SpecLite.raise_error(k)
end
