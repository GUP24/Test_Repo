--EXEC DBA.StageToDBO


CREATE procedure [STAGE].[sp_Merge_SentinelLog]
	(
		@intJobsID 				int							,
		@intSentinelID			int

	)
					     
						
/******************************************************************
Purpose :   Saves an ID into the JobRegistry which will track the progress of the
			SSIS Master merge package
			

Inputs  :   JobID
			SentinelID - ID used to track the place in the SSIS Package
						1 or higher	 	In process - last executed stage x - if job finishes with a 
										value greater than 0 then an error occurred		
										
						0 				Completed.
				
Author	:	Richard W Collins 		05/13/2009	TD# 3457 (BAEDI) and ITG #102768

History:	

Notes:		

Sample:

DECLARE	@intJobsID				int
DECLARE	@intSentinelID			int


SET @intJobsID = 1305
SET @intSentinelID = 1

EXEC 	sp_Merge_SentinelLog 	@intJobsID,
								@intSentinelID 	
								

SELECT * FROM mapjobsRegistry
WHERE mapJobsID = @intJobsID
AND KeyValue = 'BAMergeSentinel'


*******************************************************************/

AS

/*

DECLARE	@intJobsID				int
DECLARE	@intSentinelID			int

SET 	@intJobsID = 1305
SET 	@intSentinelID = 1305

*/

DECLARE @intEmployersID 		int

SELECT @intEmployersID = mapEmployersID
FROM mapJobs
WHERE mapJobsID = @intJobsID

IF(@intEmployersID > 0)
BEGIN

	IF(NOT EXISTS(SELECT  * FROM mapJobsRegistry WHERE mapJobsID = @intJobsID AND KeyValue = 'BAMergeSentinel'))
	BEGIN

		INSERT INTO mapJobsRegistry (mapEmployersID, mapJobsID, KeyValue, Value)
		SELECT @intEmployersID, @intJobsID, 'BAMergeSentinel', @intSentinelID

	END
	ELSE
	BEGIN

		UPDATE 	mjr
		SET		Value = @intSentinelID
		FROM	mapJobsRegistry mjr
		WHERE	mjr.mapJobsID = @intJobsID
		AND		mjr.KeyValue = 'BAMergeSentinel'
		
	END

END


--EXEC DBA.StageToDBO