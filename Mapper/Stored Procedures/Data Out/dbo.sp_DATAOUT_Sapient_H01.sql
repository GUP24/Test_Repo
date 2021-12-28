create procedure stage.sp_DATAOUT_Sapient_H01
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will 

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


--Delete the Table first
DELETE
FROM	DataOutSapientH01Detail
WHERE	mapJobsID = @intJobsID


INSERT INTO [DataOutSapientH01Detail] 
	(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	--[RecordID],
	[PersonsID],
	[PersonsMapperID],
	--[DependentsMapperID],
	[MapperID],
	[EmployeeClockNumber],
	[EmployeeLastName],
	[EmployeeFirstName],
	[EmployeeMiddleInitial],
	[AddressLine1],
	[AddressLine2],
	[City],
	[State],
	[ZipCode],
	[ZipCodeExtension],
	[MaritalStatus],
	[ErrorFlag],
	[ActionFlag] 
	)
	(
		SELECT	
				mapEmployersID,		--[mapEmployersID],
				mapJobsID,			--[mapJobsID],
				mapFileLoadLogID,	--[mapFileLoadLogID],
				--					--[RecordID],
				PersonsID,			--[PersonsID],
				MapperID,			--[PersonsMapperID],
				--					--[DependentsMapperID],
				MapperID,			--[MapperID],
				EmployerKey,		--[EmployeeClockNumber],
				LastName,			--[EmployeeLastName],
				FirstName,			--[EmployeeFirstName],
				MiddleName,			--[EmployeeMiddleInitial],
				Address,			--[AddressLine1],
				Address2,			--[AddressLine2],
				City,				--[City],
				State,				--[State],
				Zip,				--[ZipCode],
				Zip,				--[ZipCodeExtension],
				eeMaritalStatusID,	--[MaritalStatus],
				NULL,				--[ErrorFlag],
				NULL				--[ActionFlag] 
		FROM	Persons45
		WHERE	mapJobsID = @intJobsID
	)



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
