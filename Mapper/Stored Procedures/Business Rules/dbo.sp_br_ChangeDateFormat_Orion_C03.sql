CREATE PROCEDURE stage.sp_br_ChangeDateFormat_Orion_C03
	(
		@intEmployersID as int, 
		@intJobsID 		as int
	)


AS


/******************************************************************
Purpose :	This Proc will format dates per Orion C03 business rules

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Gopala						11/27/2006

History:	

Notes:		

Sample:

exec 	sp_br_ChangeDateFormat_Orion_C03	95,	976
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
DECLARE	@intEmployersID	int,
		@intJobsID		int
		
SELECT	@intEmployersID	=	95,
		@intJobsID		=	976
*/

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutOrionC03HumanaSTD', 'FileCreationDate',		112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutOrionC03HumanaSTD', 'TransactionCreationDate',	112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutOrionC03HumanaSTD', 'DateOfHire',				112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutOrionC03HumanaSTD', 'DateOfBirth',				112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutOrionC03HumanaSTD', 'BenefitEffectiveDate',	112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutOrionC03HumanaSTD', 'BenefitTerminationDate',	112, 	0

UPDATE	DO
SET		FileCreationDate = LEFT(FileCreationDate, 4) + '-' + SUBSTRING(FileCreationDate, 5, 2) + '-' + RIGHT(FileCreationDate, 2)
FROM	DataOutOrionC03HumanaSTD AS DO
WHERE	DO.mapEmployersID = @intEmployersID
AND		DO.mapJobsID = @intJobsID
AND		DO.FileCreationDate is not NULL

UPDATE	DO
SET		TransactionCreationDate = LEFT(TransactionCreationDate, 4) + '-' + SUBSTRING(TransactionCreationDate, 5, 2) + '-' + RIGHT(TransactionCreationDate, 2)
FROM	DataOutOrionC03HumanaSTD AS DO
WHERE	DO.mapEmployersID = @intEmployersID
AND		DO.mapJobsID = @intJobsID
AND		DO.TransactionCreationDate is not NULL

UPDATE	DO
SET		DateOfHire = LEFT(DateOfHire, 4) + '-' + SUBSTRING(DateOfHire, 5, 2) + '-' + RIGHT(DateOfHire, 2)
FROM	DataOutOrionC03HumanaSTD AS DO
WHERE	DO.mapEmployersID = @intEmployersID
AND		DO.mapJobsID = @intJobsID
AND		DO.DateOfHire is not NULL

UPDATE	DO
SET		DateOfBirth = LEFT(DateOfBirth, 4) + '-' + SUBSTRING(DateOfBirth, 5, 2) + '-' + RIGHT(DateOfBirth, 2)
FROM	DataOutOrionC03HumanaSTD AS DO
WHERE	DO.mapEmployersID = @intEmployersID
AND		DO.mapJobsID = @intJobsID
AND		DO.DateOfBirth is not NULL

UPDATE	DO
SET		BenefitEffectiveDate = LEFT(BenefitEffectiveDate, 4) + '-' + SUBSTRING(BenefitEffectiveDate, 5, 2) + '-' + RIGHT(BenefitEffectiveDate, 2)
FROM	DataOutOrionC03HumanaSTD AS DO
WHERE	DO.mapEmployersID = @intEmployersID
AND		DO.mapJobsID = @intJobsID
AND		DO.BenefitEffectiveDate is not NULL

UPDATE	DO
SET		BenefitTerminationDate = LEFT(BenefitTerminationDate, 4) + '-' + SUBSTRING(BenefitTerminationDate, 5, 2) + '-' + RIGHT(BenefitTerminationDate, 2)
FROM	DataOutOrionC03HumanaSTD AS DO
WHERE	DO.mapEmployersID = @intEmployersID
AND		DO.mapJobsID = @intJobsID
AND		DO.BenefitTerminationDate is not NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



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

go
dba.stagetodbo
go
