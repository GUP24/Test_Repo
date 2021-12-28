--EXEC DBA.StageToDBO


CREATE procedure [STAGE].[sp_Merge_Sentinel_RaiseError]
	(
		@intJobsID 				int							
	)
					     
						
/******************************************************************
Purpose :   Raise an error whenever a value other than 0 is found in the BASentinel Registry Key
			

Inputs  :   JobID
							
Author	:	Richard W Collins 		05/15/2009	TD# 3457 (BAEDI) and ITG #102768

History:	

Notes:		

Sample:

DECLARE	@intJobsID				int



SET @intJobsID = 1305

EXEC 	sp_Merge_Sentinel_RaiseError 	@intJobsID
								

SELECT * FROM mapjobsRegistry
WHERE mapJobsID = @intJobsID
AND KeyValue = 'BAMergeSentinel'


*******************************************************************/

AS

/*

DECLARE	@intJobsID				int

SET 	@intJobsID = 1305


*/

DECLARE @intEmployersID 		int

SELECT @intEmployersID = mapEmployersID
FROM mapJobs
WHERE mapJobsID = @intJobsID

IF(@intEmployersID > 0)
BEGIN

	IF(EXISTS(SELECT  * FROM mapJobsRegistry WHERE mapJobsID = @intJobsID AND KeyValue = 'BAMergeSentinel' AND ISNULL(Value,'') != '0'))
	BEGIN

		-- Raise Error
		RAISERROR('BAMerge SSIS Package Failure -- Please see RegistryKey BAMergeSentinel', 16, 1)

	END


END


--EXEC DBA.StageToDBO