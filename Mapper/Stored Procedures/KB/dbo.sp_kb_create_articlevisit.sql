CREATE PROC [stage].[sp_kb_create_articlevisit] 
(
	@intArticleId int,
	@vcUserLogonId varchar(50)
)
AS

/*************************************************************************
Purpose :	Creates a KbArticleVisit record
Inputs	:	intArticleID	- KbArticle.ArticleID that is being viewed
			vcUserLogonId	- KbUser.UserLogonId that viewed the article
Returns	:	
Created	:	01/16/2013
History	:	

*************************************************************************/

IF NOT EXISTS(	SELECT 1 
				FROM KbArticleVisit 
				WHERE ArticleId = @intArticleId 
					AND UserLogonId = @vcUserLogonId 
					AND DATEADD(MINUTE, 15, Timestamp) > GETDATE() )
BEGIN
	INSERT INTO KbArticleVisit
	(
		ArticleId,
		Timestamp,
		UserLogonId		
	)
	SELECT
		@intArticleId,
		GETDATE(),
		@vcUserLogonId
END

GO

EXEC DBA.StageToDBO

GO