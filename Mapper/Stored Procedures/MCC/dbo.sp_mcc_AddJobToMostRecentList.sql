--EXEC DBA.StageToDBO


CREATE PROCEDURE [STAGE].[sp_mcc_AddJobToMostRecentList]
	(
			@intJobsID as int,
			@intmccLoginID as int

     )  
  
AS  
  
  
/******************************************************************  
Purpose : 	This Proc will Add the specified job to the mapJobRecent Table 
			up to a maximum of 5 jobs
	
  
  
Inputs  :   JobsID,
			mccLoginID
    
Returns :   (none)
 
  
Authors :  Richard W Collins	12/10/2007
  
History:   Richard W Collins	02/18/2009
			Added extra item to list length (6 jobs now)
  
Notes:    
  
Sample:  
  
exec  sp_mcc_AddJobToMostRecentList 1000
*******************************************************************/  
  
DECLARE @intError  int  
DECLARE @varMessage  varchar(255)  
DECLARE @varSPName  varchar(50)  
  
DECLARE @intJobCount  int      
DECLARE @intMaxCount  int      
    
/*  
DECLARE @intJobsID  as int 
DECLARE @intmccLoginID as int
  
SET  @intJobsID = 1000
SET @intmccLoginID = 40

*/  
  
SET NOCOUNT ON

IF(EXISTS(SELECT * FROM mapJobs WHERE mapJobsID = @intJobsID))
BEGIN

	SET @intJobCount = 0

	IF(EXISTS(SELECT * FROM mapJobsRecent WHERE mccLoginID = @intmccLoginID) )
	BEGIN
	
		SELECT 	@intJobCount = COUNT(*)
		FROM	mapJobsRecent
		WHERE 	mccLoginID 	= @intmccLoginID
		
		IF(@intJobCount < 6)
		BEGIN
		
			UPDATE 	mjr
			SET		[JobOrder] = [JobOrder] + 1
			FROM 	mapJobsRecent mjr
			WHERE	mccLoginID = @intmccLoginID
			
		END
		ELSE
		BEGIN
			
			SELECT 	@intMaxCount = Max([JobOrder])
			FROM 	mapJobsRecent mjr
			WHERE	mccLoginID = @intmccLoginID
			
			DELETE FROM mapJobsRecent 
			WHERE	mccLoginID = @intmccLoginID
			AND		[JobOrder] = @intMaxCount
			
					
			UPDATE 	mjr
			SET		[JobOrder] = [JobOrder] + 1
			FROM 	mapJobsRecent mjr
			WHERE	mccLoginID = @intmccLoginID
		
		END
		
	END

	IF(NOT EXISTS(SELECT * FROM mapJobsRecent WHERE mccLoginID = @intmccLoginID AND mapJobsID = @intJobsID) )
	BEGIN
	
	INSERT INTO mapJobsRecent (mapJobsID, mccLoginID, JobOrder)
	SELECT @intJobsID, @intmccLoginID, 1
	
	END

END

		

SET NOCOUNT OFF





GO

