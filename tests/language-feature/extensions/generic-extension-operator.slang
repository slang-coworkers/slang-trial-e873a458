//TEST(compute):COMPARE_COMPUTE(filecheck-buffer=CHECK): -shaderobj -output-using-type -cpu

// Regression test for operator lookup through constrained generic extensions.
//
// `Box<T>` receives its operators from `extension<T : IAdd> Box<T>`. For a
// concrete instantiation whose type argument satisfies the `IAdd` constraint
// (`Box<float>`, whose `float` conforms via `extension float : IAdd`), and for
// a generic operand still carrying the constraint, ordinary operator lookup
// must find those extension-declared operators and solve their constraints —
// just like the equivalent free generic operator spelling.

interface IAdd
{
    static This add(This left, This right);
}

extension float : IAdd
{
    static float add(float left, float right)
    {
        return left + right;
    }
}

extension int : IAdd
{
    static int add(int left, int right)
    {
        return left + right;
    }
}

struct Box<T>
{
    T value;
}

extension<T : IAdd> Box<T>
{
    Box<T> operator +(Box<T> other)
    {
        return { T.add(value, other.value) };
    }

    // A member `operator+=` is reachable the same way; `[mutating]` is
    // required because it writes through the implicit `this`, and the
    // first operand must still be an l-value for it (checked by the
    // assignment `sum += right;` below).
    [mutating] Box<T> operator +=(Box<T> other)
    {
        value = T.add(value, other.value);
        return this;
    }

    // The body is a stand-in; this case pins the prefix fixity path for
    // extension-declared member operators.
    Box<T> operator -()
    {
        return { T.add(value, value) };
    }
}

// Inside a generic function the operands are still generic (`Box<T>`), so the
// extension applies with its constraint unsolved and must be carried through.
T sumOf<T : IAdd>(Box<T> left, Box<T> right)
{
    Box<T> result = left + right;
    return result.value;
}

//TEST_INPUT: set outputBuffer = out ubuffer(data=[0 0 0 0 0 0], stride=4)
RWStructuredBuffer<float> outputBuffer;

[numthreads(1, 1, 1)]
void computeMain()
{
    Box<float> left = { 1.0f };
    Box<float> right = { 2.0f };

    Box<float> result = left + right;
    outputBuffer[0] = result.value;
    // CHECK: 3

    Box<float> sum = left;
    sum += right;
    outputBuffer[1] = sum.value;
    // CHECK: 3

    outputBuffer[2] = sumOf<float>(left, right);
    // CHECK: 3

    // A second `IAdd` witness (int) makes sure the constraint solving is not
    // accidentally tied to one conforming type.
    outputBuffer[3] = sumOf<int>({ 3 }, { 4 });
    // CHECK: 7

    Box<float> doubled = -result;
    outputBuffer[4] = doubled.value;
    // CHECK: 6
}
