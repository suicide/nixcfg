{config, ...}: {
  config = {
    __cfg.opencode.antigravity.enable = true;

    programs.opencode = {
      settings = {
        agents = let
          deepseekFlash = "opencode-go/deepseek-v4.1-flash";
          museEmber = "opencode-go/muse-ember-1.1";
          exploreModel = museEmber;
          buildModel = deepseekFlash;
          implementerModel = buildModel;
          executorModel = museEmber;
          generalModel = museEmber;
          reviewerModel = "openai/gpt-6.1-terra";
          docsModel = reviewerModel;
        in {
          # Built in
          build = {
            model = buildModel;
          };
          explore = {
            model = exploreModel;
          };
          general = {
            model = generalModel;
          };

          # extras

          documentation = {
            model = docsModel;
          };
          codereviewer = {
            model = reviewerModel;
          };
          domainreviewer = {
            model = reviewerModel;
          };
          productreviewer = {
            model = reviewerModel;
          };
          implementer = {
            model = implementerModel;
          };
          executor = {
            model = executorModel;
          };
        };
      };
    };
  };
}
