CREATE PROC [stage].[sp_kb_update_articlerating] 
(
	@intArticleId int,
	@bitUseful bit,
	@bitFavorite bit,
	@vcUserLogonId varchar(50)	
)
AS

/*************************************************************************
Purpose :	Updates a KbArticleRating record
Inputs	:	intArticleId - the articleid to filter on
			bitUseful	 - the value to update KbArticleRating.Useful with
			bitFavorite	 - the value to update KbArticleRating.Favorite with
			vcUserLogonId- KbUser.UserLogonId to filter on

Returns	:	
Created	:	01/16/2013
History	:	
*************************************************************************/

SET NOCOUNT ON

UPDATE KbArticleRating
SET Useful = @bitUseful,
	Favorite = @bitFavorite,
	UpdateDate = GETDATE()
WHERE ArticleId = @intArticleId 
	AND UserLogonId = @vcUserLogonId

GO

EXEC DBA.StageToDBO

GO