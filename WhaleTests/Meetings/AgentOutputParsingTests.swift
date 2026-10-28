import XCTest
@testable import Whale

/// Lines captured from Claude Code 2.1 and Codex 0.163. These are the external formats the
/// runners depend on; a CLI update that changes them should fail here, not in chat.
final class AgentOutputParsingTests: XCTestCase {
    func testClaudeCodeStreamJSON() {
        var sawText = false
        let lines = [
            #"{"type":"system","subtype":"init","cwd":"/tmp","session_id":"0a42-s","tools":[],"mcp_servers":[{"name":"whale","status":"connected"}]}"#,
            #"{"type":"assistant","message":{"content":[{"type":"tool_use","id":"t1","name":"mcp__whale__search_meetings","input":{"query":"pricing"}}]}}"#,
            #"{"type":"stream_event","event":{"type":"content_block_delta","index":0,"delta":{"type":"text_delta","text":"Pricing moved "}}}"#,
            #"{"type":"stream_event","event":{"type":"content_block_delta","index":0,"delta":{"type":"text_delta","text":"to March."}}}"#,
            #"{"type":"result","subtype":"success","is_error":false,"result":"Pricing moved to March.","session_id":"0a42-s"}"#,
        ]
        var failure: String?
        let events = lines.flatMap { ClaudeCodeRunner.events(from: $0, sawText: &sawText, failure: &failure) }
        XCTAssertNil(failure)
        XCTAssertEqual(events, [.session("0a42-s"), .toolUse("search_meetings"), .textDelta("Pricing moved "), .textDelta("to March.")])
    }

    func testClaudeCodeResultStandsInWhenNothingStreamed() {
        var sawText = false
        var failure: String?
        let events = ClaudeCodeRunner.events(from: #"{"type":"result","is_error":false,"result":"pong"}"#, sawText: &sawText, failure: &failure)
        XCTAssertEqual(events, [.text("pong")])
    }

    /// What Claude Code prints when the account can't use it; the sentence is the error to show.
    func testClaudeCodeErrorResultBecomesTheFailure() {
        var sawText = false
        var failure: String?
        let line = #"{"type":"result","subtype":"success","is_error":true,"result":"Your organization has disabled Claude subscription access for Claude Code · Use an Anthropic API key instead, or ask your admin to enable access"}"#
        XCTAssertEqual(ClaudeCodeRunner.events(from: line, sawText: &sawText, failure: &failure), [])
        XCTAssertEqual(failure?.hasPrefix("Your organization has disabled"), true)
    }

    func testCodexExecJSON() {
        var failure: String?
        let lines = [
            #"{"type":"thread.started","thread_id":"01a1826b-b654"}"#,
            #"{"type":"turn.started"}"#,
            #"{"type":"item.started","item":{"id":"item_0","type":"mcp_tool_call","server":"whale","tool":"get_transcript","status":"in_progress"}}"#,
            #"{"type":"item.completed","item":{"id":"item_1","type":"agent_message","text":"Let me check."}}"#,
            #"{"type":"item.completed","item":{"id":"item_2","type":"agent_message","text":"They chose March."}}"#,
            #"{"type":"turn.completed","usage":{"input_tokens":17567}}"#,
        ]
        let events = lines.flatMap { CodexRunner.events(from: $0, failure: &failure) }
        XCTAssertEqual(events, [.session("01a1826b-b654"), .toolUse("get_transcript"), .text("Let me check."), .text("They chose March.")])
        XCTAssertNil(failure)
    }

    func testCodexFailureReadsTheProvidersSentence() {
        var failure: String?
        let line = #"{"type":"turn.failed","error":{"message":"{\"type\":\"error\",\"status\":400,\"error\":{\"type\":\"invalid_request_error\",\"message\":\"The 'gpt-6.1-sol' model is not supported when using Codex with a ChatGPT account.\"}}"}}"#
        _ = CodexRunner.events(from: line, failure: &failure)
        XCTAssertEqual(failure, "The 'gpt-6.1-sol' model is not supported when using Codex with a ChatGPT account.")
    }
}
