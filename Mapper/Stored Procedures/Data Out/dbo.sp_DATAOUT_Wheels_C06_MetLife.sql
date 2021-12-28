create procedure stage.sp_DATAOUT_Wheels_C06_MetLife
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int
										)

AS

/******************************************************************
Purpose :   This will Populate The DataOutBelcanC05FSAMedicalMutual table

Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   None

Authors :	Chris Richards	Created		11/27/2002
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID 		= 22
	SET @intJobsID 				= 306
*/

SET NOCOUNT ON

-- Delete the DataOutWheelsC06MetLife Tables
DELETE
FROM	DataOutWheelsC06MetLife
WHERE	mapJobsID = @intJobsID


/************************************************************
-- Insert new PERSON Data 
************************************************************/

INSERT	INTO DataOutWheelsC06MetLife(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	--[RecordID],
	[PersonsID],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[TransactionCode],
	[CustomerNumber],
	[EmployeeSocialSecurityNumber],
	[Filler4],
	[MemberSocialSecurityNumber],
	[MemberLastName],
	[MemberFirstName],
	[MemberMiddleInitial],
	[MemberBirthDate],
	[MemberMaritalStatus],
	[MemberSex],
	[RelationshipCode],
	[EmployeesEmploymentDate],
	[PersonnelIdentification],
	[Filler15],
	[SurvivorInformation],
	[ForeignAddressIndicator],
	[StreetAddress],
	[AddressLine2],
	[City],
	[State],
	[ZipCode],
	[TypeCoverage1],
	[CoverageStartDate1],
	[CoverageStopDate1],
	[GroupNumber1],
	[Subdivision1],
	[Branch1],
	[PlanCode1],
	[StatusCode1],
	[MembersCoveredCode1],
	[COBRAIndicator_EligibilityUtility],
	[EligibilityUtility1_1],
	[EligibilityUtility1_2],
	[EligibilityUtility1_3],
	[TypeCoverage2],
	[CoverageStartDate2],
	[CoverageStopDate2],
	[GroupNumber2],
	[Subdivision2],
	[Branch2],
	[PlanCode2],
	[StatusCode2],
	[MembersCoveredCode2],
	[Filler45],
	[EligibilityUtility2_1],
	[EligibilityUtility2_2],
	[EligibilityUtility2_3],
	[Filler49],
	[ProductsID],
	[ProductsEmployerKey],
	[OptionsID],
	[OptionsEmployerKey],
	[eeCoverageLevelsID],
	[CoverageBeginDate],
	[CoverageChangeDate],
	[CoverageEndDate],
	[ErrorFlag],
	[ActionFlag]
	)
	(
	SELECT
	@intEmployersID,            							-- [mapEmployersID]
	@intJobsID,                 							-- [mapJobsID]
	P.[mapFileLoadLogID],          							-- [mapFileLoadLogID]
	--[RecordID],               							-- [RecordID]
	P.[PersonsID],              							-- [PersonsID]
	P.[MapperID],               							-- [PersonsMapperID]
	NULL,                       							-- [DependentsMapperID]
	P.[MapperID],               							-- [MapperID]
	NULL,						--P.[TransactionCode],     	-- [TransactionCode]
	NULL,						--P.[CustomerNumber],      	-- [CustomerNumber]
	P.[SSN],                    							-- [EmployeeSocialSecurityNumber]
	NULL,                       							-- [Filler4]
	P.[SSN],                    							-- [MemberSocialSecurityNumber]
	P.[LastName],               							-- [MemberLastName]
	P.[FirstName],              							-- [MemberFirstName]
	P.[MiddleName],             							-- [MemberMiddleInitial]
	P.[DateOfBirth],            							-- [MemberBirthDate]
	P.[eeMaritalStatusID],      							-- [MemberMaritalStatus]
	P.[eeGenderID],             							-- [MemberSex]
	NULL,						--P.[RelationshipCode],    	-- [RelationshipCode]
	P.[HireDate],               							-- [EmployeesEmploymentDate]
	NULL,                       							-- [PersonnelIdentification]
	NULL,                       							-- [Filler15]
	NULL,                       							-- [SurvivorInformation]
	NULL,                       							-- [ForeignAddressIndicator]
	P.[Address],                							-- [StreetAddress]
	P.[Address2],               							-- [AddressLine2]
	P.[City],                   							-- [City]
	P.[State],                  							-- [State]
	P.[Zip],                    							-- [ZipCode]
	NULL,						--P.[TypeCoverage1],        -- [TypeCoverage1]
	PC.[CoverageBeginDate],     							-- [CoverageStartDate1]
	PC.[CoverageEndDate],       							-- [CoverageStopDate1]
	NULL,						--P.[GroupNumber1],        	-- [GroupNumber1]
	NULL,						--P.[Subdivision1],        	-- [Subdivision1]
	CLASS.[EmployerKey],        							-- [Branch1]
	NULL,                       							-- [PlanCode1]
	P.[eePersonStatusID],       							-- [StatusCode1]
	NULL,						--P.[MembersCoveredCode1], 	-- [MembersCoveredCode1]
	NULL,                       							-- [COBRAIndicator_EligibilityUtility]
	CAST(PC.Volume as int),                                 -- [EligibilityUtility1_1]
	NULL,                                        			-- [EligibilityUtility1_2]
	NULL,                                        			-- [EligibilityUtility1_3]
	NULL,						--P.[TypeCoverage2],       	-- [TypeCoverage2]
	PC.[CoverageBeginDate],     							-- [CoverageStartDate2]
	PC.[CoverageEndDate],       							-- [CoverageStopDate2]
	NULL,						--P.[GroupNumber2],        	-- [GroupNumber2]
	NULL,						--P.[Subdivision2],        	-- [Subdivision2]
	CLASS.[EmployerKey],        							-- [Branch2]
	NULL,                       							-- [PlanCode2]
	P.[eePersonStatusID],       							-- [StatusCode2]
	NULL,						--P.[MembersCoveredCode2], 	-- [MembersCoveredCode2]
	NULL,                       							-- [Filler45]
	CAST(PC.Volume as int),                 				-- [EligibilityUtility2_1]
	NULL,                                        			-- [EligibilityUtility2_2]
	NULL,                                        			-- [EligibilityUtility2_3]
	NULL,                                                   -- [Filler49]
	PC.[ProductsID],            							-- [ProductsID]
	PROD.[EmployerKey],         							-- [ProductsEmployerKey]
	PC.[OptionsID],             							-- [OptionsID]
	OPT.[EmployerKey],          							-- [OptionsEmployerKey]
	PC.[eeCoverageLevelsID],    							-- [eeCoverageLevelsID]
	PC.[CoverageBeginDate],     							-- [CoverageBeginDate]
	PC.[CoverageChangeDate],    							-- [CoverageChangeDate]
	PC.[CoverageEndDate],       							-- [CoverageEndDate]
	NULL,                       							-- [ErrorFlag]
	NULL                        							-- [ActionFlag]
	FROM 	Persons45 AS P
			INNER JOIN camEmployersLocation AS CEL	ON CEL.EmployersLocationID = P.EmployersLocationID
			INNER JOIN PersonCoverage45 AS PC	 	ON PC.PersonsID = P.PersonsID
			INNER JOIN camProducts AS PROD			ON PROD.ProductsID = PC.ProductsID
			INNER JOIN camOptions AS OPT			ON OPT.ProductsID = PC.ProductsID
													AND OPT.OptionsID = PC.OptionsID
			INNER JOIN camClasses AS CLASS			ON P.eeClassID = CLASS.eeClassID
	WHERE 	P.mapJobsID = @intJobsID
	AND		PROD.EmployerKey = '13'
	AND		OPT.EmployerKey = '1'
	)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem performing the Extract.'
			
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
