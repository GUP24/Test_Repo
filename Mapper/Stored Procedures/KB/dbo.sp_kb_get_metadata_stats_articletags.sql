CREATE PROC [stage].[sp_kb_get_metadata_stats_articletags]
(
	@userLogonId VARCHAR(50)
)
AS

/*************************************************************************
Purpose :	Returns article tag stats
Inputs	:	userLogonId	- KbUser.UserLogonId to filter on
Returns	:	
Created	:	01/16/2013
History	:	
*************************************************************************/

IF(ISNULL(@userLogonId, '''') = '''')
BEGIN
	SELECT -1 as Id, t.Tag as Description, COUNT(*) as Count
	FROM KbArticle a
		INNER JOIN KbArticleTag t
			ON a.ArticleId = t.ArticleId
	GROUP BY t.Tag
END
ELSE
BEGIN
	SELECT -1 as Id, t.Tag as Description, COUNT(*) as Count
	FROM KbArticle a
		INNER JOIN KbArticleTag t
			ON a.ArticleId = t.ArticleId
	WHERE CreateLogonID = @userLogonId
	GROUP BY t.Tag
END

GO

EXEC DBA.StageToDBO

GO