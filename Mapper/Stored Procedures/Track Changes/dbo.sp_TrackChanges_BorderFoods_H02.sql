   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_TrackChanges_BorderFoods_H02]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_TrackChanges_BorderFoods_H02]
GO



CREATE PROCEDURE dbo.sp_TrackChanges_BorderFoods_H02
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes between the BiWeekly Health Plans Files


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui			09/04/2002

History:	Hung Bui			09/04/2002		Created

Notes:		

Sample:

exec 	sp_TrackChanges_Sapient_C01_Biweekly_HealthPlans 18, 225, 1, -1
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @intBaseTranCount	int
DECLARE	@intRecordID 		int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intTestMode 		int
	DECLARE	@intFileLoadLogID	int
	SET 	@intEmployersID 	= 29
	SET 	@intJobsID 			= 317
	SET		@intTestMode 		= 1
	SET		@intFileLoadLogID	= -1
	
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT


/*********************************************
--Flag the New Records with a N
*********************************************/
EXEC sp_Change_Mark_New_Records		@intEmployersID, @intJobsID


/**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************/
IF @intTestMode = 0
	BEGIN

	/**********************************************************************************************	
	--		Start the Transaction
	**********************************************************************************************/
	BEGIN TRANSACTION 
	
	/**********************************************************************************************	
	--				Employee Coverage / Terminated Coverage
	**********************************************************************************************/
	--Insert the New Record into the History Table
	INSERT	INTO ArchiveDataOutBAFFEmployeesHistory
	
	SELECT	*
	FROM	DataOutBAFFEmployees
	WHERE	mapJobsID = @intJobsID
	AND		ErrorFlag IS NULL
	AND		ActionFlag IS NOT NULL

	IF @@ERROR != 0 
		BEGIN
			SET @intError = 3
			GOTO ERRORHANDLER
		END
	
	
	--Delete the Old Record from the Table
	DELETE	ADO
	FROM	ArchiveDataOutBAFFEmployees ADO
	WHERE	mapJobsID = @intJobsID
	
	IF @@ERROR != 0 
		BEGIN
			SET @intError = 4
			GOTO ERRORHANDLER
		END

	--Insert the Records into the ArchiveTerm'd Table
	INSERT	INTO ArchiveDataOutBAFFEmployees
	SELECT	*
	FROM	DataOutBAFFEmployees
	WHERE	mapJobsID = @intJobsID
	AND		ErrorFlag IS NULL
	
	IF @@ERROR != 0 
		BEGIN
			SET @intError = 5
			GOTO ERRORHANDLER
		END


	/**********************************************************************************************	
	--		Commit the Transaction
	**********************************************************************************************/
	COMMIT TRANSACTION
	
	
	END




IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	/**********************************************************************************************	
	--		ROLL BACK the Transaction
	**********************************************************************************************/
	IF @@TRANCOUNT > @intBaseTranCount
		ROLLBACK TRANSACTION
		
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

