CREATE PROCEDURE [stage].[sp_get_Tables_To_Sync]

AS

SELECT TableName FROM mapAutoSync WHERE Active = 1 ORDER BY ProcessOrder

GO

EXEC DBA.StageToDBO

GO
