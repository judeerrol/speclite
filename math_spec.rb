require_relative "./speclite"

describe "Math" do
  before do
    @a = 1
    @b = 2
  end

  after do
    # cleanup if needed
  end

  helper :add do |x, y|
    x + y
  end

  it "adds numbers" do
    sum = add(@a, @b)
    expect(sum).to eq(3)
    expect(sum > 0).to be_truthy
  end

  it "raises when dividing by zero" do
    expect(-> { 1 / 0 }).to raise_error(ZeroDivisionError)
  end

  it "can negate with to_not" do
    expect(1 + 1).to_not eq(3)
  end
end

# run the suite
SpecLite.run!
