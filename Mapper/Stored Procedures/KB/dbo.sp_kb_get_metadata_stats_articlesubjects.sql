CREATE PROC [stage].[sp_kb_get_metadata_stats_articlesubjects] 
(
	@userLogonId VARCHAR(50)
)
AS

/*************************************************************************
Purpose :	Returns subject stats
Inputs	:	userLogonId	- KbUser.UserLogonId to filter on
Returns	:	
Created	:	01/16/2013
History	:	
*************************************************************************/

IF(ISNULL(@userLogonId, '''') = '''')
BEGIN
	SELECT s.SubjectId as Id, s.Description, COUNT(*) as Count
	FROM KbArticle a
		INNER JOIN KbSubject s
			ON a.SubjectId = s.SubjectId
	GROUP BY s.SubjectId, s.Description
END
ELSE
BEGIN
	SELECT s.SubjectId as Id, s.Description, COUNT(*) as Count
	FROM KbArticle a
		INNER JOIN KbSubject s
			ON a.SubjectId = s.SubjectId
	WHERE CreateLogonID = @userLogonId
	GROUP BY s.SubjectId, s.Description
END

GO

EXEC DBA.StageToDBO

GO