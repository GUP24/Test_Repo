CREATE PROC [stage].[sp_kb_get_article_stats] 
(
	@intArticleId int
)

AS

/*************************************************************************
Purpose :	Returns stats about an article
Inputs	:	intArticleID	- KbArticle.ArticleID to return stats on
Returns	:	Custom article stats record
Created	:	01/16/2013
History	:	

*************************************************************************/

DECLARE @intFavorites INT = 0
DECLARE @intRating INT = 0
DECLARE @intViews INT = 0

SELECT 
	@intFavorites = SUM(CASE WHEN r.Favorite = 1 THEN 1 ELSE 0 END),
	@intRating = SUM(CASE WHEN r.Useful = 1 THEN 1 ELSE 0 END)
FROM KbArticleRating r	
WHERE r.ArticleId = @intArticleId

SELECT @intViews = COUNT(*)
FROM KbArticleVisit v
WHERE v.ArticleId = @intArticleId

SELECT 
	 @intArticleId as ArticleId
	,ISNULL(@intFavorites, 0) as Favorites
	,ISNULL(@intRating, 0) as Rating
	,ISNULL(@intViews, 0) as [Views]
GO

EXEC DBA.StageToDBO

GO