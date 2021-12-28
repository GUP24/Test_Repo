   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ErrorReport_LoadSummary]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ErrorReport_LoadSummary]
GO



CREATE PROCEDURE [dbo].[sp_ErrorReport_LoadSummary]
							(
							@intJobsID 	as int
							)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   	EmployersID
			JobID
		
Returns :  	None

Authors	:	Christopher Richards		$Date

History:	Thuy Bui			07/21/2004	Correct count for Total Number of Records Not Requiring Change to the Database

			Nathan Johnson		03/15/2005	Added counts for EC, DE, and DC records, etc. 
											Also added ability to "exclude" certain Error Codes.
											
			Thuy Bui			08/02/2005	Added code for DataInBAFFEOIImport
			
			Richard W Collins	10/03/2005	Per TD #190 Fixed BeneficiaryPercents INSERTED summary to use ChangeFlag = 'I'
											Updated EM records not updated to include 'R' on change flag.
											
			Richard W Collins	09/25/2006	Per TD #1365 - Added Summary for Life70
			
			Richard W Collins	02/26/2007	Per TD #2165 - Fixed Summary for Life70/CCP to show VWB

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE	@intCount		int
DECLARE	@intCountErrors	int


SET NOCOUNT ON



/*
DECLARE	@intJobsID	int

SET	@intJobsID		= xxx
*/

-- Create Temp Table.
Create Table #tmpLoadSummary
	(
	RecordType		varchar(100),
	Description		varchar(255),
	Total			int
	)
	
	
-- Create temp table of Error/Warning Codes to ignore in the summary.
Create Table #Ignore (ErrorFlag	varchar(12))

INSERT INTO #Ignore select '50015'


/*************************************************************
			EM Records
 *************************************************************/
	--Total Records Received.
		SELECT	@intCount = Count(RecordID)
		FROM	BAFFInEmployees
		WHERE	mapJobsID = @intJobsID
		AND	ISNULL(ErrorFlag, '') not in (select * from #Ignore)
		
		INSERT INTO #tmpLoadSummary
		SELECT	'EM',
			'Records Received',
			@intCount		
	
	--Total Records Errored.
		SELECT	@intCountErrors = Count(RecordID)
		FROM	BAFFInEmployees
		WHERE	mapJobsID = @intJobsID
		AND	ErrorFlag IS NOT NULL
		AND	ErrorFlag not in (select * from #Ignore)

	
		INSERT INTO #tmpLoadSummary
		SELECT	'EM',
			'Records with Errors',
			@intCountErrors
			
	--Total Records Inserted.
		SELECT	@intCount = Count(PersonsID)
		FROM	Persons50 P
		WHERE	mapJobsID = @intJobsID
		AND		ChangeFlag = 'I'
		
		INSERT INTO #tmpLoadSummary
		SELECT	'EM',
			'Records INSERTED into Database',
			@intCount
			
			
	--Total Records Updated.
		SELECT @intCount = Count(P.PersonsID)  
		FROM Persons50 P  
			LEFT OUTER JOIN PersonInfoValue50 PIV		ON  P.mapJobsID = PIV.mapJobsID
									AND P.PersonsID = PIV.PersonsID  
			LEFT OUTER JOIN PersonOrgDateValue50 PODV	ON  P.mapJobsID = PODV.mapJobsID
									AND P.PersonsID = PODV.PersonsID  
			LEFT OUTER JOIN PersonOrgValue50 POV		ON  P.mapJobsID = POV.mapJobsID
									AND P.PersonsID = POV.PersonsID  
			LEFT OUTER JOIN PersonSalaryValue50 PSV		ON  P.mapJobsID = PSV.mapJobsID
									AND P.PersonsID = PSV.PersonsID  
			LEFT OUTER JOIN BAFFInEmployees EM 		ON  P.mapJobsID = EM.mapJobsID
									AND P.mapEmployersID = EM.mapEmployersID
									AND P.SSN = EM.SSN
		WHERE P.mapJobsID = @intJobsID  
		AND  (  
			ISNULL(P.ChangeFlag, '') = 'U'  
			OR ISNULL(PIV.ChangeFlag, '') = 'U'  
			OR ISNULL(PODV.ChangeFlag, '') = 'U'  
			OR ISNULL(POV.ChangeFlag, '') = 'U'  
			OR ISNULL(PSV.ChangeFlag, '') = 'U'  
		  )  
		AND ISNULL(EM.ErrorFlag, '') = ''
				
		INSERT INTO #tmpLoadSummary
		SELECT	'EM',
			'Records UPDATED to Database',
			@intCount
	
			
	--Records not requiring Update
		SELECT @intCount = Count(P.PersonsID)  
		FROM	Persons50 P
			LEFT OUTER JOIN PersonInfoValue50 PIV 		ON  P.mapJobsID = PIV.mapJobsID
									AND P.PersonsID = PIV.PersonsID
			LEFT OUTER JOIN PersonOrgDateValue50 PODV 	ON P.mapJobsID = PODV.mapJobsID
									AND P.PersonsID = PODV.PersonsID
			LEFT OUTER JOIN PersonOrgValue50 POV 		ON P.mapJobsID = POV.mapJobsID
									AND P.PersonsID = POV.PersonsID
			LEFT OUTER JOIN PersonSalaryValue50 PSV		ON P.mapJobsID = PSV.mapJobsID
									AND P.PersonsID = PSV.PersonsID
			LEFT OUTER JOIN BAFFInEmployees EM 		ON  P.mapJobsID = EM.mapJobsID
									AND P.mapEmployersID = EM.mapEmployersID
									AND P.SSN = EM.SSN
		WHERE	P.mapJobsID = @intJobsID
		-- Added 'R' to change flag requirement - RWC
		AND	ISNULL(P.ChangeFlag, 'P') IN ('S', 'P', 'R')
		AND	ISNULL(PIV.ChangeFlag, 'P') IN ('S', 'P', 'R')
		AND	ISNULL(PODV.ChangeFlag, 'P') IN ('S', 'P', 'R')
		AND	ISNULL(POV.ChangeFlag, 'P') IN ('S', 'P', 'R')
		AND	ISNULL(PSV.ChangeFlag, 'P') IN ('S', 'P', 'R')
		AND	ISNULL(EM.ErrorFlag, '') = ''		
			
		INSERT INTO #tmpLoadSummary
		SELECT	'EM',
			'Records Not Requiring Change to the Database',
			@intCount
		

/*************************************************************
			EC Records
 *************************************************************/
	--Total Records Received.
		SELECT	@intCount = Count(RecordID)
		FROM	BAFFInEmployeeCoverage
		WHERE	mapJobsID = @intJobsID
		AND	ISNULL(ErrorFlag, '') not in (select * from #Ignore)
		
		INSERT INTO #tmpLoadSummary
		SELECT	'EC',
			'Records Received',
			@intCount
	
	--Total Records Errored.
		SELECT	@intCountErrors = Count(RecordID)
		FROM	BAFFInEmployeeCoverage
		WHERE	mapJobsID = @intJobsID
		AND		ErrorFlag IS NOT NULL
		
		INSERT INTO #tmpLoadSummary
		SELECT	'EC',
			'Records with Errors',
			@intCountErrors
			

	--Total Records Inserted.
		SELECT	@intCount = Count(PersonsID)
		FROM	AppPersonCoverage50 
		WHERE	mapJobsID = @intJobsID
		AND		ChangeFlag = 'I'
		
		SELECT	@intCount = @intCount + Count(PersonsID)
		FROM	PendingPersCoverage50 
		WHERE	mapJobsID = @intJobsID
		AND		ChangeFlag = 'I'

		INSERT INTO #tmpLoadSummary
		SELECT	'EC',
			'Records INSERTED into Database',
			@intCount
			
			
	--Total Records Updated.
		SELECT	@intCount = Count(PersonsID)
		FROM	AppPersonCoverage50 
		WHERE	mapJobsID = @intJobsID
		AND		ChangeFlag = 'U'
		
		SELECT	@intCount = @intCount + Count(PersonsID)
		FROM	PendingPersCoverage50 
		WHERE	mapJobsID = @intJobsID
		AND		ChangeFlag = 'U'

		INSERT INTO #tmpLoadSummary
		SELECT	'EC',
			'Records UPDATED to Database',
			@intCount
	
			
	--Records not requiring Update
		SELECT	@intCount = Count(PersonsID)
		FROM	AppPersonCoverage50 
		WHERE	mapJobsID = @intJobsID
		AND	IsNull(ChangeFlag, 'P') IN ('S', 'P')
			
		SELECT	@intCount = @intCount + Count(PersonsID)
		FROM	PendingPersCoverage50 
		WHERE	mapJobsID = @intJobsID
		AND	IsNull(ChangeFlag, 'P') IN ('S', 'P')

		INSERT INTO #tmpLoadSummary
		SELECT	'EC',
			'Records Not Requiring Change to the Database',
			@intCount


/*************************************************************
			DE Records
 *************************************************************/
	--Total Records Received.
		SELECT	@intCount = Count(RecordID)
		FROM	BAFFInDependents
		WHERE	mapJobsID = @intJobsID
		AND	ISNULL(ErrorFlag, '') not in (select * from #Ignore)
		
		INSERT INTO #tmpLoadSummary
		SELECT	'DE',
			'Records Received',
			@intCount
	
	--Total Records Errored.
		SELECT	@intCountErrors = Count(RecordID)
		FROM	BAFFInDependents
		WHERE	mapJobsID = @intJobsID
		AND		ErrorFlag IS NOT NULL
		
		INSERT INTO #tmpLoadSummary
		SELECT	'DE',
			'Records with Errors',
			@intCountErrors
			
	--Total Records Inserted.
		SELECT	@intCount = Count(DependentsID)
		FROM	Dependents50 
		WHERE	mapJobsID = @intJobsID
		AND		ChangeFlag = 'I'
		
		INSERT INTO #tmpLoadSummary
		SELECT	'DE',
			'Records INSERTED into Database',
			@intCount
			
			
	--Total Records Updated.
		SELECT	@intCount = Count(DependentsID)
		FROM	Dependents50 
		WHERE	mapJobsID = @intJobsID
		AND		ChangeFlag = 'U'
		
		INSERT INTO #tmpLoadSummary
		SELECT	'DE',
			'Records UPDATED to Database',
			@intCount
	
			
	--Records not requiring Update
		SELECT	@intCount = Count(DependentsID)
		FROM	Dependents50 
		WHERE	mapJobsID = @intJobsID
		AND	IsNull(ChangeFlag, 'P') IN ('S', 'P')
			
		INSERT INTO #tmpLoadSummary
		SELECT	'DE',
			'Records Not Requiring Change to the Database',
			@intCount


/*************************************************************
			DC Records
 *************************************************************/
	--Total Records Received.
		SELECT	@intCount = Count(RecordID)
		FROM	BAFFInDependentCoverage
		WHERE	mapJobsID = @intJobsID
		AND	ISNULL(ErrorFlag, '') not in (select * from #Ignore)
		
		INSERT INTO #tmpLoadSummary
		SELECT	'DC',
			'Records Received',
			@intCount
			
	--Total Records Errored.
		SELECT	@intCountErrors = Count(RecordID)
		FROM	BAFFInDependentCoverage
		WHERE	mapJobsID = @intJobsID
		AND		ErrorFlag IS NOT NULL
		
		INSERT INTO #tmpLoadSummary
		SELECT	'DC',
			'Records with Errors',
			@intCountErrors
			
	--Total Records Inserted.
		SELECT	@intCount = Count(DependentsID)
		FROM	AppDependentCoverage50 
		WHERE	mapJobsID = @intJobsID
		AND		ChangeFlag = 'I'
		
		INSERT INTO #tmpLoadSummary
		SELECT	'DC',
			'Records INSERTED into Database',
			@intCount
			
			
	--Total Records Updated.
		SELECT	@intCount = Count(DependentsID)
		FROM	AppDependentCoverage50 
		WHERE	mapJobsID = @intJobsID
		AND		ChangeFlag = 'U'
		
		INSERT INTO #tmpLoadSummary
		SELECT	'DC',
			'Records UPDATED to Database',
			@intCount
	
			
	--Records not requiring Update
		SELECT	@intCount = Count(DependentsID)
		FROM	AppDependentCoverage50 
		WHERE	mapJobsID = @intJobsID
		AND	IsNull(ChangeFlag, 'P') IN ('S', 'P')
			
		INSERT INTO #tmpLoadSummary
		SELECT	'DC',
			'Records Not Requiring Change to the Database',
			@intCount

/*************************************************************
		Beneficiary Coverage Percent Records
 *************************************************************/

	--Total Records Received.
		SELECT	@intCount = Count(RecordID)
		FROM	BAFFInBeneficiaryPercentage
		WHERE	mapJobsID = @intJobsID
		AND	ISNULL(ErrorFlag, '') not in (select * from #Ignore)
		
		INSERT INTO #tmpLoadSummary
		SELECT	'BP',
			'Records Received',
			@intCount
				
	--Total Records Errored.
		SELECT	@intCountErrors = Count(RecordID)
		FROM	BAFFInBeneficiaryPercentage
		WHERE	mapJobsID = @intJobsID
		AND		ErrorFlag IS NOT NULL
		
		INSERT INTO #tmpLoadSummary
		SELECT	'BP',
			'Records with Errors',
			@intCountErrors


	--Total Records Inserted.
		SELECT	@intCount = Count(DependentsID)
		FROM	BeneficiaryCoveragePercents50 
		WHERE	mapJobsID = @intJobsID
		AND		ChangeFlag = 'I'
		
		INSERT INTO #tmpLoadSummary
		SELECT	'BP',
			'Records INSERTED into Database',
			@intCount

	--Records not requiring Update
		SELECT	@intCount = Count(DependentsID)
		FROM	BeneficiaryCoveragePercents50 
		WHERE	mapJobsID = @intJobsID
		AND	IsNull(ChangeFlag, 'P') IN ('S', 'P')
			
		INSERT INTO #tmpLoadSummary
		SELECT	'BP',
			'Records Not Requiring Change to the Database',
			@intCount

/*************************************************************
		OrgField Records
 *************************************************************/

	INSERT INTO #tmpLoadSummary
	SELECT	'O1', 'Records Received', count(*) from BAFFInOrgFieldsValues 
		where mapJobsID = @intJobsID and RecordType = 'O1' 

	INSERT INTO #tmpLoadSummary
	SELECT	'O1', 'Records with Errors', count(*) from BAFFInOrgFieldsValues 
		where mapJobsID = @intJobsID and RecordType = 'O1' 
		and ErrorFlag is not null

	INSERT INTO #tmpLoadSummary
	SELECT	'O2', 'Records Received', count(*) from BAFFInOrgFieldsValues 
		where mapJobsID = @intJobsID and RecordType = 'O2' 

	INSERT INTO #tmpLoadSummary
	SELECT	'O2', 'Records with Errors', count(*) from BAFFInOrgFieldsValues 
		where mapJobsID = @intJobsID and RecordType = 'O2' 
		and ErrorFlag is not null

	INSERT INTO #tmpLoadSummary
	SELECT	'O3', 'Records Received', count(*) from BAFFInOrgFieldsValues 
		where mapJobsID = @intJobsID and RecordType = 'O3' 

	INSERT INTO #tmpLoadSummary
	SELECT	'O3', 'Records with Errors', count(*) from BAFFInOrgFieldsValues 
		where mapJobsID = @intJobsID and RecordType = 'O3' 
		and ErrorFlag is not null

	INSERT INTO #tmpLoadSummary
	SELECT	'O4', 'Records Received', count(*) from BAFFInOrgFieldsValues 
		where mapJobsID = @intJobsID and RecordType = 'O4' 

	INSERT INTO #tmpLoadSummary
	SELECT	'O4', 'Records with Errors', count(*) from BAFFInOrgFieldsValues 
		where mapJobsID = @intJobsID and RecordType = 'O4' 
		and ErrorFlag is not null

	INSERT INTO #tmpLoadSummary
	SELECT	'O5', 'Records Received', count(*) from BAFFInOrgFieldsValues 
		where mapJobsID = @intJobsID and RecordType = 'O5' 

	INSERT INTO #tmpLoadSummary
	SELECT	'O5', 'Records with Errors', count(*) from BAFFInOrgFieldsValues 
		where mapJobsID = @intJobsID and RecordType = 'O5' 
		and ErrorFlag is not null

	INSERT INTO #tmpLoadSummary
	SELECT	'O6', 'Records Received', count(*) from BAFFInOrgFieldsValues 
		where mapJobsID = @intJobsID and RecordType = 'O6' 

	INSERT INTO #tmpLoadSummary
	SELECT	'O6', 'Records with Errors', count(*) from BAFFInOrgFieldsValues 
		where mapJobsID = @intJobsID and RecordType = 'O6' 
		and ErrorFlag is not null

	INSERT INTO #tmpLoadSummary
	SELECT	'O7', 'Records Received', count(*) from BAFFInOrgFieldsValues 
		where mapJobsID = @intJobsID and RecordType = 'O7' 

	INSERT INTO #tmpLoadSummary
	SELECT	'O7', 'Records with Errors', count(*) from BAFFInOrgFieldsValues 
		where mapJobsID = @intJobsID and RecordType = 'O7' 
		and ErrorFlag is not null

	INSERT INTO #tmpLoadSummary
	SELECT	'O8', 'Records Received', count(*) from BAFFInOrgFieldsValues 
		where mapJobsID = @intJobsID and RecordType = 'O8' 

	INSERT INTO #tmpLoadSummary
	SELECT	'O8', 'Records with Errors', count(*) from BAFFInOrgFieldsValues 
		where mapJobsID = @intJobsID and RecordType = 'O8' 
		and ErrorFlag is not null

	INSERT INTO #tmpLoadSummary
	SELECT	'O9', 'Records Received', count(*) from BAFFInOrgFieldsValues 
		where mapJobsID = @intJobsID and RecordType = 'O9' 

	INSERT INTO #tmpLoadSummary
	SELECT	'O9', 'Records with Errors', count(*) from BAFFInOrgFieldsValues 
		where mapJobsID = @intJobsID and RecordType = 'O9' 
		and ErrorFlag is not null


/*************************************************************
		PREMIUM PAYMENT Tables
 *************************************************************/
		--Total Records Received.
		SELECT	@intCount = Count(RecordID)
		FROM	DataInBAFFPremiumPayment
		WHERE	mapJobsID = @intJobsID
		AND	ISNULL(ErrorFlag, '') not in (select * from #Ignore)
		
		INSERT INTO #tmpLoadSummary
		SELECT	'Premium Payment',
			'Records Received',
			@intCount
			
			
		--Total Records Errored.
		SELECT	@intCountErrors = Count(RecordID)
		FROM	DataInBAFFPremiumPayment
		WHERE	mapJobsID = @intJobsID
		AND		ErrorFlag IS NOT NULL
		
		INSERT INTO #tmpLoadSummary
		SELECT	'Premium Payment',
			'Records with Errors',
			@intCountErrors


		--Total Records Inserted.
		SELECT	@intCount = Count(PremiumPaymentID)
		FROM	PremiumPayment65 
		WHERE	mapJobsID = @intJobsID
--		AND		ChangeFlag != 'E'
		AND		ChangeFlag = 'I'
		
		INSERT INTO #tmpLoadSummary
		SELECT	'Premium Payment',
			'Records INSERTED into Database',
			@intCount


/*************************************************************
		DataInBAFFEOIImport
 *************************************************************/
		--Total Records Received.
		SELECT	@intCount = Count(RecordID)
		FROM	DataInBAFFEOIImport
		WHERE	mapJobsID = @intJobsID
		AND		ISNULL(ErrorFlag, '') not in (select * from #Ignore)
		
		INSERT INTO #tmpLoadSummary
		SELECT	'EOI Import',
				'Records Received',
				@intCount
			
			
		--Total Records Errored.
		SELECT	@intCountErrors = Count(RecordID)
		FROM	DataInBAFFEOIImport
		WHERE	mapJobsID = @intJobsID
		AND		ErrorFlag IS NOT NULL
		
		INSERT INTO #tmpLoadSummary
		SELECT	'EOI Import',
				'Records with Errors',
				@intCountErrors


		--Total Records Inserted.
		SELECT	@intCount = Count(EOIImportID)
		FROM	CampusEOIImport66
		WHERE	mapJobsID = @intJobsID
		AND		ChangeFlag != 'E'
		
		INSERT INTO #tmpLoadSummary
		SELECT	'EOI Import',
				'Records INSERTED into Database',
				@intCount

/*************************************************************
		DataInH02VWBLife70
 *************************************************************/
		--Total Records Received.
		SELECT	@intCount = Count(RecordID)
		FROM	DataInVWBLife70
		WHERE	mapJobsID = @intJobsID
		AND		ISNULL(ErrorFlag, '') not in (select * from #Ignore)
		
		INSERT INTO #tmpLoadSummary
		SELECT	'VWB',
				'Records Received',
				@intCount
			
		
		--IF any Life 70 Records are present, remove all
		--EC and EM from tmp table
		IF(@intCount > 0)
		BEGIN
			DELETE FROM #tmpLoadSummary
			WHERE RecordType In ('EM','EC')
		
		END
		
		
		--Total Records Errored.
		SELECT	@intCountErrors = Count(RecordID)
		FROM	DataInVWBLife70
		WHERE	mapJobsID = @intJobsID
		AND		ErrorFlag IS NOT NULL
		
		INSERT INTO #tmpLoadSummary
		SELECT	'VWB',
				'Records with Errors',
				@intCountErrors

		--Total Records Updated.
		SELECT	@intCountErrors = Count(RecordID)
		FROM	DataInVWBLife70
		WHERE	mapJobsID = @intJobsID
		AND		ErrorFlag IS NULL
		
		INSERT INTO #tmpLoadSummary
		SELECT	'VWB',
				'Records UPDATED to Database',
				@intCountErrors

	

/*************************************************************
	Delete Totals for RecordTypes not sent (i.e., don't
	report EC, DE, or DC if the totals are zero.)
 *************************************************************/
	delete from #tmpLoadSummary
	where RecordType in
	(
		select RecordType
		from #tmpLoadSummary
		--where RecordType not in ('EM', 'Total')
		group by RecordType
		having sum([Total]) = 0
	)



SET NOCOUNT OFF

SELECT	*
FROM	#tmpLoadSummary


SET NOCOUNT ON

drop table #Ignore
Drop Table #tmpLoadSummary






IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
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
