   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_TrackChanges_Sapient_H01]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_TrackChanges_Sapient_H01]
GO



CREATE PROCEDURE dbo.sp_TrackChanges_Sapient_H01
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes between the Delta Dental Files


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @intBaseTranCount	int
DECLARE	@intRecordID 		int


--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT

/*********************************************
--Flag the New Records with a N
*********************************************/
UPDATE	DO
SET		ActionFlag = 'N'
FROM	DataOutSapientH01Detail DO
		LEFT JOIN ArchiveDataOutSapientH01Detail ADO ON DO.mapJobsID = ADO.mapJobsID
													AND DO.MapperID = ADO.MapperID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ErrorFlag IS NULL
AND		ADO.MapperID IS NULL


/*********************************************
--Flag the New Records with a C
*********************************************/
UPDATE	DO
SET		ActionFlag = 'C'
FROM	DataOutSapientH01Detail DO
		INNER JOIN ArchiveDataOutSapientH01Detail ADO ON DO.mapJobsID = ADO.mapJobsID
													AND DO.MapperID = ADO.MapperID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ErrorFlag IS NULL
AND		(
		DO.EmployeeClockNumber != ADO.EmployeeClockNumber 		OR
		DO.EmployeeLastName != ADO.EmployeeLastName 			OR
		DO.EmployeeFirstName != ADO.EmployeeFirstName 			OR
		DO.EmployeeMiddleInitial != ADO.EmployeeMiddleInitial 	OR
		DO.AddressLine1 != ADO.AddressLine1 					OR
		DO.AddressLine2 != ADO.AddressLine2 					OR
		DO.City != ADO.City 									OR
		DO.State != ADO.State 									OR
		DO.ZipCode != ADO.ZipCode 								OR
		DO.ZipCodeExtension != ADO.ZipCodeExtension 			OR
		DO.MaritalStatus != ADO.MaritalStatus
		)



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
	INSERT	INTO ArchiveDataOutSapientH01DetailHistory
	SELECT	*
	FROM	DataOutSapientH01Detail
	WHERE	mapJobsID = @intJobsID
	AND		ActionFlag IN ('N','C')
	AND		ErrorFlag IS NULL

	IF @@ERROR != 0 
		BEGIN
		SET @intError = 3
		GOTO ERRORHANDLER
		END
	
	
	--Delete the Old Record from the Table
	DELETE	ADO
	FROM	ArchiveDataOutSapientH01Detail ADO
	WHERE	mapJobsID = @intJobsID
	
	IF @@ERROR != 0 
		BEGIN
		SET @intError = 4
		GOTO ERRORHANDLER
		END

	--Insert the Records into the ArchiveTerm'd Table
	INSERT	INTO ArchiveDataOutSapientH01Detail
	SELECT	*
	FROM	DataOutSapientH01Detail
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

