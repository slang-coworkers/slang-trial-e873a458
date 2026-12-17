//TEST(compute):COMPARE_COMPUTE(filecheck-buffer=CHECK): -shaderobj -output-using-type -cpu

// Regression test for operator lookup through constrained generic extensions.
//
// `Box<T>` receives `operator+` from `extension<T : IAdd> Box<T>`. For
// `Box<float>`, whose `float` satisfies the `IAdd` constraint, ordinary
// operator lookup at `left + right` must find that extension-declared
// operator and solve the constraint, just like the equivalent free generic
// operator spelling does.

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
}

//TEST_INPUT: set outputBuffer = out ubuffer(data=[0 0], stride=4)
RWStructuredBuffer<float> outputBuffer;

[numthreads(1, 1, 1)]
void computeMain()
{
    Box<float> left = { 1.0f };
    Box<float> right = { 2.0f };
    Box<float> result = left + right;
    outputBuffer[0] = result.value;
    // CHECK: 3
}
