CREATE PROCEDURE stage.sp_Sync_InsertUpdate_mapJobsESOPolicyDirConfig
(
	@mapJobsESOPolicyDirConfigID	as int,
	@mapJobsID						as int,
	@Policy							as varchar(50),
	@FilePath						as varchar(255)
)

AS

/******************************************************************

Purpose :	This Proc will insert data from mapJobsESOPolicyDirConfig 
			to sync into a new mapper region
			
Inputs  :   ESOPolicyDirConfigID
			JobID
			Policy
			FilePath
		
Returns :   None

Authors	:	Jeremy Gannaway		11/03/2010

History	:	

Notes	:		

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

IF NOT EXISTS(SELECT mapJobsESOPolicyDirConfigID FROM mapJobsESOPolicyDirConfig WHERE mapJobsESOPolicyDirConfigID = @mapJobsESOPolicyDirConfigID)
BEGIN
	SET IDENTITY_INSERT mapJobsESOPolicyDirConfig ON 

	INSERT INTO mapJobsESOPolicyDirConfig
	( 
		[mapJobsESOPolicyDirConfigID], 
		[mapJobsID], 
		[Policy], 
		[FilePath]
	)
	VALUES 
	(
		@mapJobsESOPolicyDirConfigID, 
		@mapJobsID, 
		@Policy, 
		@FilePath
	)

	SET IDENTITY_INSERT mapJobsESOPolicyDirConfig OFF
END

IF @@ERROR != 0 
	BEGIN
		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 'Error There was a Problem Inserting data into mapJobsESOPolicyDirConfig'			

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
