CREATE PROCEDURE [stage].[sp_get_FieldFormats_CompareChanges_Only]
(
    @intJobID  as int
)

AS

/******************************************************************
Purpose : This Proc will return a list of all FileFormats for a job with CompareChanges set to 1

Inputs :

Returns :

Authors : Sean Dwyer  01/23/2013

History :

Notes :

*******************************************************************/

SELECT DISTINCT MFF.FormatName, FF.*
FROM mapFieldFormats FF
  INNER JOIN mapJobsFileFormats JFF ON FF.mapFileFormatsID = JFF.mapFileFormatsID
  INNER JOIN mapFileFormats MFF ON FF.mapFileFormatsID = MFF.mapFileFormatsID
WHERE mapJobsID = @intJobID
  AND  JFF.Active = 1
  AND  FF.FileActive = 1
  AND  FF.TableActive = 1
  AND     FF.CompareChanges = 1
ORDER BY
  FF.mapFileFormatsID,
  FF.FieldOrder

RETURN

GO

EXEC DBA.StageToDBO

GO


