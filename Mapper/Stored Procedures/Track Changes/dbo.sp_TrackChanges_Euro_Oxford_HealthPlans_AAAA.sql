CREATE  PROCEDURE stage.sp_TrackChanges_Euro_Oxford_HealthPlans_AAAA
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will sp_TrackChanges_Euro_Oxford_HealthPlans_AAAA file


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui				11/17/2003

History:	Hung Bui				11/17/2003	Created

			Thuy Bui				04/22/2005	sp_TC_StampTermDate was using product 1 instead of product 6

			Thuy Bui				12/16/2005	TD #788, Euro-C07-AAAA LTD: Old addresses sent on terminations
			
			Thuy Bui				05/18/2006	TD #1356, Euro AAAA C07 Interface Update
Notes:		

Sample:

exec 	sp_TrackChanges_Euro_Oxford_HealthPlans_AAAA	45, 443, 1, -1
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @intBaseTranCount	int
DECLARE	@intRecordID 		int

DECLARE	@varTableName		varchar(255)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intTestMode		int
	DECLARE	@intFileLoadLogID	int

	SET @intEmployersID 		= 45
	SET @intJobsID 				= 443
	SET	@intTestMode			= 1
	SET	@intFileLoadLogID		= -1
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT


/*********************************************
		Flag the New Records with a N
*********************************************/
EXEC sp_Change_Mark_New_Records		@intEmployersID, 
									@intJobsID, 
									@vcAdditionalClause	= '',
									@intAddBackTerm		= 1,
									@intAddBackChange	= 0


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

/**********************************************************************************************	
		Set Coverage End Date for termed records
**********************************************************************************************/
DECLARE	@varValue	varchar(255)
SET		@varValue = CAST(GETDATE() as varchar)

SET	@varTableName = 'DataOutEuroOxfordHealthPlansAAAA'

EXEC dbo.sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
								@intJobsID 				= @intJobsID,
								@varTableName			= @varTableName,
								@varActionFlag			= 'T',
								@varDOFieldName			= 'TerminationDate',
								@intCoverageDate		= 1,
								@varCampusVersionTable	= '50',
								@varDateMinus1Day		= 'CoverageBeginDate',
								@varProductEmployerKey	= '6',
								@varDateForNulls		= @varValue,
								@intConvertDateFormat	= 101


/**********************************************************************************************	
		Only send termination record once
**********************************************************************************************/
EXEC	dbo.sp_br_DoNotSendTerm	@intJobsID 		= @intJobsID,
								@vcTableName	= 'DataOutEuroOxfordHealthPlansAAAA',
								@vcColumnName	= 'TerminationDate',
								@intTimeOrDays	= 1


/**********************************************************************************************	
		Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1,
							@intLogErrorsToArchive = 1

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


/**********************************************************************************************	
		Euro-C07-AAAA LTD: Old addresses sent on terminations
**********************************************************************************************/
UPDATE	DO
SET		[AddressChangeDate]		=	P.[AddressChangeDate],
		[FirstName]				=	P.[FirstName],
		[MiddleInitial]			=	P.[MiddleName],
		[LastName]				=	P.[LastName],
		[DateOfBirth]			=	P.[DateOfBirth],
		[Title]					=	P.[eeSalutationID],
		[SocialSecurityNumber]	=	P.[SSN],
		[HireDate]				=	P.[HireDate],
		[AnnualSalary]			=	Sal.[Salary1Value],
		[Sex]					=	P.[eeGenderID],
		[Address1]				=	P.[Address],
		[Address2]				=	P.[Address2],
		[City]					=	P.[City],
		[State]					=	P.[State],
		[Location]				=	Org5.[EmployerKey],
		[LocationChangeDate]	=	P.[LocationChangeDate]
FROM	DataOutEuroOxfordHealthPlansAAAA AS DO
		INNER JOIN Persons50 AS P				ON	P.[mapJobsID]		=	DO.[mapJobsID]
												AND	P.[MapperID]		=	DO.[MapperID]
		LEFT JOIN PersonSalaryValue50 AS Sal	ON	Sal.[mapJobsID]		=	P.[mapJobsID]
												AND	Sal.[EmployersID]	=	P.[EmployersID]
												AND	Sal.[PersonsID]		=	P.[PersonsID]
		LEFT JOIN PersonOrgValue50 AS Org5		ON	Org5.[mapJobsID]	=	P.[mapJobsID]
												AND	Org5.[EmployersID]	=	P.[EmployersID]
												AND	Org5.[PersonsID]	=	P.[PersonsID]
		INNER JOIN camOrgFieldsValues31 AS cOrg	ON	cOrg.[EmployersID]	=	Org5.[EmployersID]
												AND	cOrg.[OrgFieldID]	=	Org5.[OrgField5ID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID


/*************************************************************************
BUSINESS RULE
*************************************************************************/
-- SalaryEffectiveDate
UPDATE	DO
SET		[SalaryEffectiveDate] = DO.[SalaryDataChangeDate]
FROM	DataOutEuroOxfordHealthPlansAAAA AS DO
		INNER JOIN ArchiveDataOutEuroOxfordHealthPlansAAAA AS ADO
			ON 	ADO.[mapJobsID]  				= DO.[mapJobsID] 
			AND	ADO.[MapperID] 					= DO.[MapperID]
			AND	ISNULL(ADO.[AnnualSalary], 0) 	!= ISNULL(DO.[AnnualSalary], 0)
WHERE	DO.[mapJobsID] = @intJobsID


-- AddressEffectiveDate
UPDATE	DO
SET		[AddressEffectiveDate] = DO.[AddressChangeDate]
FROM	DataOutEuroOxfordHealthPlansAAAA AS DO
		INNER JOIN ArchiveDataOutEuroOxfordHealthPlansAAAA AS ADO
			ON 	ADO.[mapJobsID]  	= DO.[mapJobsID] 
			AND	ADO.[MapperID] 		= DO.[MapperID]
			AND	(
					ISNULL(ADO.[Address1], '') 	!= ISNULL(DO.[Address1], '') OR
					ISNULL(ADO.[Address2], '') 	!= ISNULL(DO.[Address2], '') OR
					ISNULL(ADO.[City], '') 		!= ISNULL(DO.[City], '') OR
					ISNULL(ADO.[State], '') 	!= ISNULL(DO.[State], '') 
				)
WHERE	DO.[mapJobsID] = @intJobsID


-- LocationChangeDate
UPDATE	DO
SET		[LocationChangeDate] = Org5.[DataChangeDate]
FROM	DataOutEuroOxfordHealthPlansAAAA AS DO
		INNER JOIN ArchiveDataOutEuroOxfordHealthPlansAAAA AS ADO
			ON 	ADO.[mapJobsID]  			= 	DO.[mapJobsID] 
			AND	ADO.[MapperID] 				= 	DO.[MapperID]
			AND	ISNULL(ADO.[Location], '') 	!= 	ISNULL(DO.[Location], '')
		INNER JOIN PersonOrgValue50 AS Org5		
			ON	Org5.[mapJobsID]			=	DO.[mapJobsID]
			AND	Org5.[PersonsID]			=	DO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID


SET	@varTableName = 'DataOutEuroOxfordHealthPlansAAAA'

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'DateOfBirth', 			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'HireDate', 			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'SalaryEffectiveDate', 	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'AddressEffectiveDate', 101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'LocationChangeDate', 	101


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem executing sp_Change_Mark_New_Records stored procedure.'
			WHEN 2 THEN 'Error There was a Problem executing sp_br_ArchiveDataOut stored procedure.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
