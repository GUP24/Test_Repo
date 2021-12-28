CREATE PROC [stage].[sp_kb_get_metadata_stats_articletypes]
(
	@userLogonId VARCHAR(50)
)
AS

/*************************************************************************
Purpose :	Returns article type stats
Inputs	:	userLogonId	- KbUser.UserLogonId to filter on
Returns	:	
Created	:	01/16/2013
History	:	
*************************************************************************/

IF(ISNULL(@userLogonId, '''') = '''')
BEGIN
	SELECT t.ArticleTypeId as Id, t.Description, COUNT(*) as Count
	FROM KbArticle a
		INNER JOIN KbArticleType t
			ON a.ArticleTypeId = t.ArticleTypeId
	GROUP BY t.ArticleTypeId, t.Description
END
ELSE
BEGIN
	SELECT t.ArticleTypeId as Id, t.Description, COUNT(*) as Count
	FROM KbArticle a
		INNER JOIN KbArticleType t
			ON a.ArticleTypeId = t.ArticleTypeId
	WHERE CreateLogonID = @userLogonId
	GROUP BY t.ArticleTypeId, t.Description
END

GO

EXEC DBA.StageToDBO

GO