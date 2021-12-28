CREATE PROCEDURE stage.sp_populate_COB_Coverage
								(
								@intEmployersID as int, 
								@intJobsID 		as int,
								@intDemo		as int = 0
								)

AS


/******************************************************************
Purpose :	This Proc will populate the Mapper's COB Coverage table with data in the BAFF's
			table

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui			07/17/2002	

History:	Hung Bui			07/17/2002	Created

			Richard W Collins	08/23/2005	Removed TRUNC. and Replaced with DELETE FROM
Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET	@intEmployersID = $
SET	@intJobsID = $

exec 	sp_populate_COB_Coverage @intEmployersID, @intJobsID
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @iAudiltID	int

SET @iAudiltID = -99

SET @intDemo = ISNULL(@intDemo, 0)

-- Clean out old data
DELETE FROM PersonCOBCoverage50

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


IF @intDemo = 0
	BEGIN
		-- Add new data
		INSERT 	INTO PersonCOBCoverage50

		SELECT	COB.[mapEmployersID] AS mapEmployersID,
				COB.[mapJobsID] AS mapJobsID,
				COB.[mapFileLoadLogID] AS mapFileLoadLogID,
				COB.[RecordID] AS PersonCOBCoverageID,
				Null AS CampusPersonCOBCoverageID,
				e.[RecordID] AS PersonsID,
				Null AS CampusPersonsID,
				ce.[EmployersID] AS EmployersID,
				COB.[PHLastName] AS PHLastName,
				COB.[PHFirstName] AS PHFirstName,
				COB.[PHMiddleName] AS PHMiddleName,
				COB.[PHSSN] AS PHSSN,
				COB.[OICompanyName] AS OICompanyName,
				COB.[OIInsuranceTypeID] AS OIInsuranceType,
				COB.[OIPlanName] AS OIPlanName,
				COB.[OIPolicyNumber] AS OIPolicyNumber,
				COB.[OIRefQualifierID] AS OIRefQualifierID,
				COB.[OICoverageLevel] AS OICoverageLevel,
				COB.[OIEffectiveDate] AS OIEffectiveDate,
				COB.[OITerminationDate] AS OITerminationDate,
				COB.[OtherEmpProdInsurance] AS OtherEmpProdInsurance,
				COB.[ResponsiblePayerSequenceID] AS ResponsiblePayerSequence,
				COB.[EmployerKey] AS EmployerKey,
				GETDATE() AS DataChangeDate,
				@iAudiltID AS AuditLogonID,
				Null AS ChangeFlag 

		FROM	BAFFInEmployees AS e
				INNER JOIN camEmployers AS ce ON ce.EmployerKey = CAST(e.mapEmployersID AS VARCHAR)
				INNER JOIN DataInBAFFCOBCoverage AS COB
					ON COB.SSN = e.SSN

		WHERE	e.mapEmployersID = @intEmployersID
		AND		e.mapJobsID = @intJobsID
		AND		(e.ErrorFlag IS NULL)
		AND		(COB.ErrorFlag IS NULL)


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 2

				GOTO ERRORHANDLER
			END
	END
	

RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the PersonCOBCoverage45 Tables.'
			WHEN 2 THEN 'Error There was a Problem inserting records into PersonCOBCoverage45 Tables.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
