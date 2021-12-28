create procedure stage.sp_br_UpdateJobFileName
								(
								@intEmployersID 				as int, 
								@intJobsID 						as int
								)


AS


/******************************************************************
Purpose :	This Proc will update the job FileName based on the StaticFileName and StaticErrorFile RegistryKeys.
			If these keys are not present no changes will be made to the filename on either the mapFileCreator table or
			the mapErrorReport table
			

Inputs  :   @intEmployersID					=	Mapper EmployersID
			@intJobsID						=	Mapper Job ID
					
Returns :   None

Authors	:	Richard W Collins		03/17/2006

History:	Richard W Collins		03/17/2006		Created		TD #922 (BAEDI) 

Notes:		

Sample:

DECLARE		@intEmployersID					int
DECLARE		@intJobsID						int

SET 		@intEmployersID					= 	xx
SET			@intJobsID 						= 	xxx
	
exec 		sp_br_UpdateJobFileName 		@intEmployersID, @intJobsID
*******************************************************************/

DECLARE	@intError					int
DECLARE	@varMessage					varchar(255)
DECLARE	@varSPName					varchar(50)

DECLARE	@varStaticFileName			varchar(255)
DECLARE	@varStaticErrorFileName		varchar(255)
DECLARE @intDateFormat 				int

/*
	DECLARE		@intEmployersID					int
	DECLARE		@intJobsID						int
		
	SET 		@intEmployersID					= 	xx
	SET			@intJobsID 						= 	xxx
	
*/


SET NOCOUNT ON
/*************************************************************************
	Update FileName in mapFileCreator if the StaticFileName key is present
*************************************************************************/
EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'StaticFileName', @varStaticFileName OUTPUT


IF 	ISNULL(@varStaticFileName,0) = 0
	GOTO ErrorReport

	
IF 	ISNULL(@varStaticFileName,0) != 1
	BEGIN
		SET 	@intDateFormat = CAST(@varStaticFileName as int)
		-- Stamp the date
		UPDATE 	mapFileCreator
		SET 	FileName = CONVERT(varchar,GetDate(), 101)
		WHERE 	mapJobsID = @intJobsID
		-- Convert the date
		EXEC sp_br_ChangeDateFormat @intEmployersID, @intJobsID, 'mapFileCreator','FileName', @intDateFormat
	END

	
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END

ErrorReport:
/*************************************************************************
	Update ErrorReport FileName in mapErrorReport if the StaticErrorFileName key is present
*************************************************************************/
exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'StaticErrorFileName', @varStaticErrorFileName OUTPUT


IF 	ISNULL(@varStaticErrorFileName,0) = 0
	GOTO ExitProc

	
IF 	ISNULL(@varStaticErrorFileName,0) != 1
	BEGIN
		SET 	@intDateFormat = CAST(@varStaticErrorFileName as int)
		-- Stamp the date
		UPDATE 	mapErrorReport
		SET 	FileName = CONVERT(varchar,GetDate(), 101)
		WHERE 	mapJobsID = @intJobsID
		-- Convert the date
		EXEC sp_br_ChangeDateFormat @intEmployersID, @intJobsID, 'mapErrorReport','FileName', @intDateFormat
	END


	
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 2
		GOTO 	ERRORHANDLER
	END

ExitProc:

RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a problem Updating the mapFileCreator FileName.'
			WHEN 2 THEN 'Error There was a problem Updating the mapErrorReport FileName.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
