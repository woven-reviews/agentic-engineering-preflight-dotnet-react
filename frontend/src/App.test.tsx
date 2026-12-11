import { afterEach, describe, expect, it, vi } from "vitest";
import { cleanup, render, screen } from "@testing-library/react";
import { App } from "./App";

afterEach(() => {
  cleanup();
  vi.unstubAllGlobals();
});

describe("App", () => {
  it("shows the success state when the preflight check resolves ok", async () => {
    vi.stubGlobal(
      "fetch",
      vi.fn().mockResolvedValue({
        ok: true,
        json: () => Promise.resolve({ database: "ok" }),
      }),
    );

    render(<App />);

    expect(await screen.findByText("✅ Stack is up")).toBeInTheDocument();
    expect(screen.getByText("database: ok")).toBeInTheDocument();
    expect(screen.getByText("WOVEN-PREFLIGHT-GREEN")).toBeInTheDocument();
    expect(
      screen.getByRole("link", { name: "Return to Woven to unlock your assessment" }),
    ).toHaveAttribute(
      "href",
      "https://scenarios.woventeams.com/preflight/passed?key=WOVEN-PREFLIGHT-GREEN",
    );
  });

  it("shows the error state when the preflight check rejects", async () => {
    vi.stubGlobal("fetch", vi.fn().mockRejectedValue(new Error("network down")));

    render(<App />);

    expect(await screen.findByText("❌ Stack check failed")).toBeInTheDocument();
    expect(screen.getByText("Error: network down")).toBeInTheDocument();
    expect(screen.queryByText("WOVEN-PREFLIGHT-GREEN")).not.toBeInTheDocument();
    expect(screen.queryByRole("link")).not.toBeInTheDocument();
  });
});
