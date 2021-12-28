CREATE PROC [stage].[sp_kb_get_articlerating] 
(
	@intArticleId int,
	@vcUserLogonId varchar(50)	
)
AS

/*************************************************************************
Purpose :	Returns the article rating of an article and user
Inputs	:	intArticleID	- KbArticle.ArticleID to filter on
			vcUserLogonId	- KbUser.UserLogonId to filter on
Returns	:	KbArticleRating record
Created	:	01/16/2013
History	:	

*************************************************************************/

SET NOCOUNT ON

--Create KbArticleRating record if it doesn't exist for @intArticleId and @vcUserLogonId
IF NOT EXISTS(	SELECT 1 
				FROM KbArticleRating 
				WHERE ArticleId = @intArticleId 
					AND UserLogonId = @vcUserLogonId )
BEGIN
	INSERT INTO KbArticleRating
	(
		ArticleId,
		Useful,
		Favorite,
		UserLogonId,
		UpdateDate
	)
	SELECT
		@intArticleId,
		0,
		0,		
		@vcUserLogonId,
		GETDATE()
END

SELECT *
FROM KbArticleRating
WHERE ArticleId = @intArticleId 
	AND UserLogonId = @vcUserLogonId 

GO

EXEC DBA.StageToDBO

GO