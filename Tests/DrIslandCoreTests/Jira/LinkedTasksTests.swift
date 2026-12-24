import Foundation
import Testing

@testable import DrIslandCore

@Suite struct LinkedTasksTests {
    private let site = URL(string: "https://acme.atlassian.net")!

    private func task(_ key: String, flagged: Bool = false) -> JiraTask {
        JiraTask(
            key: key, summary: "Simulador", status: "In Review", category: .inProgress, priority: nil,
            url: site.appendingPathComponent("browse/\(key)"), assignee: "Ana Nunes", isFlagged: flagged)
    }

    @Test func linksTheKnownTaskWithItsState() {
        let link = LinkedTasks(tasks: [task("TEP-7")], site: site).link(for: "feat(TEP-7): novo passo")
        #expect(link?.key == "TEP-7" && link?.task?.status == "In Review")
        #expect(link?.tip == "TEP-7 · Simulador\nEstado: In Review · de Ana Nunes")
        #expect(link?.spoken == "task TEP-7, In Review")
    }

    @Test func aKnownTaskWinsOverAnEarlierUnknownKey() {
        #expect(LinkedTasks(tasks: [task("TEP-7")], site: site).link(for: "TEP-1 e TEP-7")?.key == "TEP-7")
    }

    @Test func anUnknownTaskLinksByItsKeyAlone() {
        let links = LinkedTasks(tasks: [task("TEP-7")], site: site)
        let link = links.link(for: "Corrigir o login (TEP-99)")
        #expect(link?.url.absoluteString == "https://acme.atlassian.net/browse/TEP-99" && link?.task == nil)
        #expect(link?.tip == "Abrir TEP-99 no Jira" && link?.spoken == "task TEP-99")
        #expect(links.link(for: "ABC-3 - outro projeto")?.key == "ABC-3")
    }

    @Test func whatOnlyLooksLikeAKeyIsNotATask() {
        let links = LinkedTasks(tasks: [task("TEP-7")], site: site)
        #expect(links.link(for: "Trocar MD5 por SHA-256") == nil)
        #expect(links.link(for: "Atualizar dependências") == nil)
    }

    @Test func withoutJiraNothingIsLinked() {
        #expect(LinkedTasks().link(for: "TEP-7 - novo passo") == nil)
    }

    @Test func theBlockedTaskSaysSo() {
        #expect(LinkedTasks(tasks: [task("TEP-7", flagged: true)]).link(for: "TEP-7")?.tip.contains("Bloqueada · Estado") == true)
    }

    @Test(arguments: [
        ("TEP-7 - novo passo", "novo passo"), ("[TEP-7] novo passo", "novo passo"), ("TEP-7: novo passo", "novo passo"),
        ("TEP-7 novo passo", "novo passo"), ("feat(TEP-7): novo passo", "feat(TEP-7): novo passo"), ("TEP-7", "TEP-7"),
        ("TEP-77 novo passo", "TEP-77 novo passo"),
    ])
    func theTitleDropsTheKeyThatStartsIt(title: String, shown: String) {
        #expect(LinkedTasks.title(title, without: "TEP-7") == shown)
    }
}
