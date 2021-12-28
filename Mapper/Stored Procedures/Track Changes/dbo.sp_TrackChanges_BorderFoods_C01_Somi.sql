CREATE PROCEDURE stage.sp_TrackChanges_BorderFoods_C01_Somi
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes between the Weekly SBS COBRA New Hires Files


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards	2/7/2003

History:	Christopher Richards	2/7/2003	Created
			Hung Bui				04/22/2003	Modified
												field # 2 and 20. 
												If the coverage change date has changed from the previous file, 
												we need to send two records. One with the 'a' in field 2 and the
												coverage change date from the previous file in field 20. Another
												one with the 'c' in field 2 and the current coverage change date
												in field 20.
												The record that has the effective date from the previous file 
												should have field # 2 set to æaÆ
												The record that has the effective date of the current coverage
												change date should have field # 2 set to æcÆ 
Notes:		

Sample:

exec 	sp_TrackChanges_Northside_C10_MGM	24, 246, 1, -1
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @intBaseTranCount	int
DECLARE	@intRecordID 		int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intTestMode		int
	DECLARE	@intFileLoadLogID	int

	SET @intEmployersID 		= 29
	SET @intJobsID 				= 342
	SET	@intTestMode			= 1
	SET	@intFileLoadLogID		= -1
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT


/*********************************************
--Flag the New Records with a N
*********************************************/
EXEC sp_Change_Mark_New_Records		@intEmployersID, 
									@intJobsID, 
									@vcAdditionalClause	= '',
									@intAddBackTerm		= 0,
									@intAddBackChange	= 0


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

/**********************************************************************************************	
--		Update some info based on the Archive
**********************************************************************************************/

/************
	Employee
************/
-- Get the SSN info if it Changes
UPDATE	DO
SET		EmployeeMemberID = ADO.EmployeeMemberID,
		ChangeSocialSecurityNumber = DO.EmployeeSSN,
		ActionFlag = 'MC'		
FROM	DataOutBorderFoodsC01SOMIEnrollee DO
		INNER JOIN ArchiveDataOutBorderFoodsC01SOMIEnrollee ADO ON DO.MapperID = ADO.MapperID
WHERE	DO.mapJobsID = @intJobsID
AND		ADO.ChangeSocialSecurityNumber IS NULL
AND		DO.EmployeeSSN != ADO.EmployeeSSN
		

--Set 'a's for New Hires		
UPDATE	DO
SET		ActionCode = 'a'
FROM	DataOutBorderFoodsC01SOMIEnrollee DO
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ActionFlag = 'N'		

		
--Update Changes for CoverageChangeDate
UPDATE	DO
SET		ActionCode = 'c',
		ActionFlag = 'EC1'		
FROM	DataOutBorderFoodsC01SOMIEnrollee DO
		INNER JOIN ArchiveDataOutBorderFoodsC01SOMIEnrollee ADO ON DO.[MapperID] = ADO.[MapperID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNULL(DO.[CurrentBenefitEffectiveDate], '') != ISNULL(ADO.[CurrentBenefitEffectiveDate], '')
		

INSERT	INTO DataOutBorderFoodsC01SOMIEnrollee(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[ActionCode],
		[EmployeeSSN],
		[EmployeeMemberID],
		[GroupNumber],
		[LastName],
		[FirstName],
		[Sex],
		[Filler9],
		[BirthDate],
		[EffectiveDate],
		[FamilyTerminationDate],
		[CommentCode],
		[MiddleInitial],
		[Location],
		[DependentMasterCoverage],
		[EmployeeBenefitClass],
		[SpouseBenefitClass],
		[DependentBenefitClass],
		[CurrentBenefitEffectiveDate],
		[EmploymentDate],
		[Filler22],
		[Salary],
		[Filler24],
		[ShortTermDisiblittyVolume],
		[Filler26],
		[Address1],
		[Address2],
		[City],
		[State],
		[ZipCode],
		[Phone],
		[PlanNumber],
		[Filler34],
		[COBDate],
		[Filler36],
		[Status],
		[IndividualTerminationDate],
		[Filler39],
		[VolumeEffectiveDate],
		[Filler41],
		[EnrolleeVariableField1],
		[EnrolleeVariableField2],
		[EnrolleeVariableField3],
		[EnrolleeVariableField4],
		[EnrolleeChangeReason],
		[ChangeSocialSecurityNumber],
		[Filler48],
		[CampusProductsID],
		[ProductEmployerKey],
		[CampusOptionsID],
		[OptionEmployerKey],
		[CampuseeCoverageLevelsID],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intFileLoadLogID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				B.[PersonsID],                                                    -- [PersonsID]
				B.[PersonsMapperID],                                              -- [PersonsMapperID]
				B.[DependentsMapperID],                                           -- [DependentsMapperID]
				B.[MapperID],                                                     -- [MapperID]
				B.[RecordType],                                                   -- [RecordType]
				'a',                                                   			-- [ActionCode]
				B.[EmployeeSSN],                                                  -- [EmployeeSSN]
				B.[EmployeeMemberID],                                             -- [EmployeeMemberID]
				B.[GroupNumber],                                                  -- [GroupNumber]
				B.[LastName],                                                     -- [LastName]
				B.[FirstName],                                                    -- [FirstName]
				B.[Sex],                                                          -- [Sex]
				B.[Filler9],                                                      -- [Filler9]
				B.[BirthDate],                                                    -- [BirthDate]
				B.[EffectiveDate],                                                -- [EffectiveDate]
				B.[FamilyTerminationDate],                                        -- [FamilyTerminationDate]
				B.[CommentCode],                                                  -- [CommentCode]
				B.[MiddleInitial],                                                -- [MiddleInitial]
				B.[Location],                                                     -- [Location]
				B.[DependentMasterCoverage],                                      -- [DependentMasterCoverage]
				B.[EmployeeBenefitClass],                                         -- [EmployeeBenefitClass]
				B.[SpouseBenefitClass],                                           -- [SpouseBenefitClass]
				B.[DependentBenefitClass],                                        -- [DependentBenefitClass]
				B.[CurrentBenefitEffectiveDate],                                  -- [CurrentBenefitEffectiveDate]
				B.[EmploymentDate],                                               -- [EmploymentDate]
				B.[Filler22],                                                     -- [Filler22]
				B.[Salary],                                                       -- [Salary]
				B.[Filler24],                                                     -- [Filler24]
				B.[ShortTermDisiblittyVolume],                                    -- [ShortTermDisiblittyVolume]
				B.[Filler26],                                                     -- [Filler26]
				B.[Address1],                                                     -- [Address1]
				B.[Address2],                                                     -- [Address2]
				B.[City],                                                         -- [City]
				B.[State],                                                        -- [State]
				B.[ZipCode],                                                      -- [ZipCode]
				B.[Phone],                                                        -- [Phone]
				B.[PlanNumber],                                                   -- [PlanNumber]
				B.[Filler34],                                                     -- [Filler34]
				B.[COBDate],                                                      -- [COBDate]
				B.[Filler36],                                                     -- [Filler36]
				B.[Status],                                                       -- [Status]
				B.[IndividualTerminationDate],                                    -- [IndividualTerminationDate]
				B.[Filler39],                                                     -- [Filler39]
				B.[VolumeEffectiveDate],                                          -- [VolumeEffectiveDate]
				B.[Filler41],                                                     -- [Filler41]
				B.[EnrolleeVariableField1],                                       -- [EnrolleeVariableField1]
				B.[EnrolleeVariableField2],                                       -- [EnrolleeVariableField2]
				B.[EnrolleeVariableField3],                                       -- [EnrolleeVariableField3]
				B.[EnrolleeVariableField4],                                       -- [EnrolleeVariableField4]
				B.[EnrolleeChangeReason],                                         -- [EnrolleeChangeReason]
				B.[ChangeSocialSecurityNumber],                                   -- [ChangeSocialSecurityNumber]
				B.[Filler48],                                                     -- [Filler48]
				B.[CampusProductsID],                                             -- [CampusProductsID]
				B.[ProductEmployerKey],                                           -- [ProductEmployerKey]
				B.[CampusOptionsID],                                              -- [CampusOptionsID]
				B.[OptionEmployerKey],                                            -- [OptionEmployerKey]
				B.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				NULL,                                                           -- [ErrorFlag]
				'TC'                                                            -- [ActionFlag]
			FROM 	DataOutBorderFoodsC01SOMIEnrollee A 
					INNER JOIN ArchiveDataOutBorderFoodsC01SOMIEnrollee B 
						ON A.mapJobsID = B.mapJobsID
						AND A.MapperID = B.MapperID
			WHERE 	A.[mapJobsID] = @intJobsID
			AND		A.[ActionFlag] = 'EC1'
		)


/************
	Dependent
************/
--Set 'a's for New Hires		
UPDATE	DO
SET		ActionCode = 'a'
FROM	DataOutBorderFoodsC01SOMIDependent DO
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ActionFlag = 'N'		

--Update Changes for SSN
UPDATE	DO
SET		DependentSocialSecurityNumber = ADO.DependentSocialSecurityNumber,
		NewDependentSocialSecurityNumber = D.SSN,
		ActionFlag = 'MC'		
FROM	DataOutBorderFoodsC01SOMIDependent DO
		INNER JOIN ArchiveDataOutBorderFoodsC01SOMIDependent ADO ON DO.MapperID = ADO.MapperID
		INNER JOIN Dependents45 D 								ON DO.MapperID = D.MapperID
WHERE	DO.mapJobsID = @intJobsID
AND		ADO.NewDependentSocialSecurityNumber IS NULL
AND		DO.DependentSocialSecurityNumber != ADO.DependentSocialSecurityNumber

--Update Changes for FirstName
UPDATE	DO
SET		FirstName = ADO.FirstName,
		NewDependentFirstName = UPPER(D.FirstName),
		ActionFlag = 'MC'		
FROM	DataOutBorderFoodsC01SOMIDependent DO
		INNER JOIN ArchiveDataOutBorderFoodsC01SOMIDependent ADO ON DO.MapperID = ADO.MapperID
		INNER JOIN Dependents45 D 								ON DO.MapperID = D.MapperID
WHERE	DO.mapJobsID = @intJobsID
AND		ADO.NewDependentFirstName IS NULL
AND		DO.FirstName != ADO.FirstName

--Update Changes for DOB
UPDATE	DO
SET		BirthDate = ADO.BirthDate,
		NewDependentBirthDate = D.DateOfBirth,
		ActionFlag = 'MC'		
FROM	DataOutBorderFoodsC01SOMIDependent DO
		INNER JOIN ArchiveDataOutBorderFoodsC01SOMIDependent ADO ON DO.MapperID = ADO.MapperID
		INNER JOIN Dependents45 D 								ON DO.MapperID = D.MapperID
WHERE	DO.mapJobsID = @intJobsID
AND		ADO.NewDependentBirthDate IS NULL
AND		DO.BirthDate != ADO.BirthDate

EXEC sp_br_ChangeDateFormat	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC01SOMIDependent', 'BirthDate', 112

--Update Changes for Sex
UPDATE	DO
SET		Sex = ADO.Sex,
		NewDependentSex = CASE D.eeGenderID
									WHEN 1 THEN 'm'
									WHEN 2 THEN 'f'
									WHEN 0 THEN 'u'
							END,
		ActionFlag = 'MC'		
FROM	DataOutBorderFoodsC01SOMIDependent DO
		INNER JOIN ArchiveDataOutBorderFoodsC01SOMIDependent ADO ON DO.MapperID = ADO.MapperID
		INNER JOIN Dependents45 D 								ON DO.MapperID = D.MapperID
WHERE	DO.mapJobsID = @intJobsID
AND		ADO.NewDependentSex IS NULL
AND		DO.Sex != ADO.Sex


IF @@ERROR != 0 
	BEGIN
		SET @intError = 6
		GOTO ERRORHANDLER
	END



/**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1

IF @@ERROR != 0 
	BEGIN
		SET @intError = 10

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem executing sp_Change_Mark_New_Records stored procedure.'
			WHEN 2 THEN 'Error There was a Problem inserting termed records into DataOutNorthsideC10MGM table.'
			WHEN 3 THEN 'Error There was a Problem inserting termed records into DataOutNorthsideQCDDependent table.'
			WHEN 4 THEN 'Error There was a Problem inserting records into DataOutNorthsideC10MGMHistory table.'
			WHEN 5 THEN 'Error There was a Problem inserting records into DataOutNorthsideQCDDependentHistory table.'
			WHEN 6 THEN 'Error There was a Problem deleting records from ArchiveDataOutNorthsideC10MGM table.'
			WHEN 7 THEN 'Error There was a Problem deleting records from ArchiveDataOutNorthsideQCDDependent table.'
			WHEN 8 THEN 'Error There was a Problem inserting records into ArchiveDataOutNorthsideC10MGM table.'
			WHEN 9 THEN 'Error There was a Problem inserting records into ArchiveDataOutNorthsideQCDDependent table.'
			WHEN 10 THEN 'Encountered Unknown Problem.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
