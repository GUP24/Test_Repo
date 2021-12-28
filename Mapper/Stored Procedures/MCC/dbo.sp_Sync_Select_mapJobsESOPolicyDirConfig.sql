CREATE PROCEDURE stage.sp_Sync_Select_mapJobsESOPolicyDirConfig
(
	@intEmployersID as int, 
	@intJobsID 		as int
)


AS

/******************************************************************

Purpose :	This Proc will select data from mapJobsESOPolicyDirConfig 
			to sync into a new mapper region
			
Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Jeremy Gannaway		11/03/2010

History	:	

Notes	:		

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

SELECT	
	[mapJobsESOPolicyDirConfigID], 
	[mapJobsID], 
	[Policy], 
	[FilePath]
FROM	mapJobsESOPolicyDirConfig
WHERE	mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 'Error There was a Problem Selecting data for mapJobsESOPolicyDirConfig'			

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
