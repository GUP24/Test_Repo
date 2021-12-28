SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_populate_DependentCoverage    Script Date: 4/5/2002 10:25:44 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_populate_DependentCoverage]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
	drop procedure [dbo].[sp_populate_DependentCoverage]
GO

CREATE PROCEDURE [dbo].[sp_populate_DependentCoverage]
	@iEmpID	int,
	@iJobId	int,
	@iDemo	int = 0

/******************************************************************
Purpose :   This stored procedure will populate data from the BAFFInDependentCoverage table
			to the DependentCoverage table

Inputs  :	@iEmpID		Employers ID
			@iJobID		Job ID

Returns :   None

Authors :	Hung Bui	Created		08/16/2001
			Hung Bui		Mofified	07/17/2002

			Hung Bui		Mofified	07/17/2002
			Added ProductStartDate field

			Hung Bui		Mofified	03/13/2003
			5.0

			Nathan Johnson		Modified	01/04/2005
			Added code to cascade EC errors to DC records 
			(if the DC records aren't already errored out).

			Nathan Johnson		Modified 	03/02/2005
			Changed the cascaded error to use new Error Code, and
			write errors to mapErrors table.
			
			Richard W Collins	Modified	08/23/2005
			Removed TRUNC. and Replaced with DELETE FROM
*******************************************************************/

AS

SET NOCOUNT ON

DECLARE @iErrNo	int
DECLARE @iAudiltID	int

DECLARE	@vcMsg	varchar(255)

SET @iAudiltID = -99

SET @iDemo = ISNULL(@iDemo, 0)


-- Cascade Errors from EC down to DC (if DC records aren't already errored out)
UPDATE	dc
SET	ErrorFlag = 50017
FROM	BAFFInEmployeeCoverage AS ec 
		INNER JOIN camEmployers AS ce 
			ON ce.EmployerKey = CAST(ec.mapEmployersID AS VARCHAR)
		INNER JOIN BAFFInDependents AS d 
			ON d.EmployeeSSN = ec.SSN
		INNER JOIN BAFFInDependentCoverage AS dc 
			ON dc.DependentsID = d.DependentsID
			AND dc.ProductsID = ec.ProductsID 
			AND dc.OptionsID = ec.OptionsID
		WHERE	ec.mapEmployersID = @iEmpID
		AND	ec.mapJobsID = @iJobId
		AND 	ec.ErrorFlag is not null
--		AND	dc.ErrorFlag is null

INSERT INTO 	mapErrors
(	mapJobsID,
	mapErrorCodesID,
	RecordID,
	ColumnName,
	TableName,
	CampusData,
	ErrorType,
	InternalReview,
	ExternalReview
)
	SELECT 	@iJobId, 
		50017, 
		dc.RecordID,
		'ProductsID',
		'BAFFInDependentCoverage',
		null, 
		'E',
		0,
		1
	FROM 	BAFFInDependentCoverage dc 
	WHERE	dc.ErrorFlag = 50017



BEGIN TRANSACTION Populate_DC_Trans

-- Clean out old data
DELETE FROM AppDependentCoverage50

IF @@ERROR != 0
	BEGIN
		ROLLBACK TRANSACTION Populate_DC_Trans

		SET @iErrNo = 1
		
		GOTO ERRORHANDLER
	END
	
IF @iDemo = 0
	BEGIN
		-- Add new data
		INSERT 	INTO AppDependentCoverage50

		SELECT	dc.mapEmployersID AS mapEmployersID,
				dc.mapJobsID AS mapJobsID,
				dc.mapFileLoadLogID AS mapFileLoadLogID,
				Null AS AppDepRecordID,
				dc.RecordID AS DependentCoveragesID,
				Null AS CampusDependentCoveragesID,
				d.DependentsID AS DependentsID,
				Null AS CampusDependentsID,
				ec.RecordID AS PersonsCoverageID,
				Null AS CampusPersonsCoverageID,
				CE.[EmployersID] AS [EmployersID],
				dc.ProductStartDate AS ProductStartDate,
				-- CAST(dc.HasCOB AS tinyint) AS HasCOB,
				dc.CoverageBeginDate AS CoverageBeginDate,
				dc.CoverageChangeDate AS CoverageChangeDate,
				dc.CoverageEndDate AS CoverageEndDate,
				dc.[TerminationAssignmentDate] AS [TerminationAssignmentDate],
				dc.PseudoSSN AS PseudoSSN,
				-- dc.COBRABegin AS COBRABegin,
				-- dc.COBRAEnd AS COBRAEnd,
				-- dc.COBRAPaidThru AS COBRAPaidThru,
				2 AS eeElectionTypeID,							-- HTB Default for now
				35 AS eeEventID,								-- HTB Default for now
				GETDATE() AS EventDate,
				dc.PCPName1 AS PCPName1,
				dc.PCPName2 AS PCPName2,
				dc.[EstPCP1Patient] AS [EstPCP1Patient],
				dc.[EstPCP2Patient] AS [EstPCP2Patient],
				dc.[AssignmentDate] AS [AssignmentDate],
				ISNULL(OverAgeFlag, 0) AS OverageCoverageFlag,
				dc.EmployerKey AS EmployerKey,
				1 AS eeApprovalFlagID,
				'-99' AS ApprovedBy,
				GETDATE() AS ApprovalDate,
				Null AS RejectionReason,
				Null AS ProofDocument,
				Null AS ProofSubmissionDate,
				Null AS SaveOrder,
				Null AS [PriorCoverageMonth],
				Null AS [ReasonID],
				Null AS [ReasonText],
				Null AS AppPersonRecordID,
				GETDATE() AS DataChangeDate,
				@iAudiltID AS AuditLogonID,
				Null AS ChangeFlag

		FROM	BAFFInEmployeeCoverage AS ec 
				INNER JOIN camEmployers AS ce 
					ON ce.EmployerKey = CAST(ec.mapEmployersID AS VARCHAR)
				INNER JOIN BAFFInDependents AS d 
					ON d.EmployeeSSN = ec.SSN
				INNER JOIN BAFFInDependentCoverage AS dc 
					ON dc.DependentsID = d.DependentsID
					AND dc.ProductsID = ec.ProductsID 
					AND dc.OptionsID = ec.OptionsID

		WHERE	ec.mapEmployersID = @iEmpID
		AND		ec.mapJobsID = @iJobId
		AND		(ec.ErrorFlag IS NULL)
		AND		(d.ErrorFlag IS NULL)
		AND		(dc.ErrorFlag IS NULL)

		ORDER BY	
				d.DependentsID


		IF @@ERROR != 0
			BEGIN
				ROLLBACK TRANSACTION Populate_DC_Trans

				SET @iErrNo = 2

				GOTO ERRORHANDLER
			END


		--Purge the data for the load
		DELETE FROM DependentCOBCoverage50


		/************************************************************
		--Insert the PERSON Data into  -- DependentCOBCoverage50 --
		************************************************************/
		INSERT	INTO DependentCOBCoverage50(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PersonsID],
				[CampusPersonsID],
				[DependentsID],
				[CampusDependentsID],
				[PersonCOBCoverageID],
				[CampusPersonCOBCoverageID],
				[CoverageBeginDate],
				[CoverageEndDate],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID],
				[ChangeFlag]
				)
				(
				SELECT 	DISTINCT
						@iEmpID,                                               				-- [mapEmployersID]
						@iJobId,                                                    		-- [mapJobsID]
						COBA.[mapFileLoadLogID],                                        	-- [mapFileLoadLogID]
						E.[RecordID],                                                  		-- [PersonsID]
						Null,                                            					-- [CampusPersonsID]
						d.[DependentsID],                                               	-- [DependentsID]
						Null,                                         						-- [CampusDependentsID]
						COBA.[COB_ID],                                        				-- [PersonCOBCoverageID]
						Null,                                  								-- [CampusPersonCOBCoverageID]
						COBA.[CoverageBeginDate],                                          	-- [CoverageBeginDate]
						COBA.[CoverageEndDate],                                            	-- [CoverageEndDate]
						COBA.[EmployerKey],                                                	-- [EmployerKey]
						GETDATE(),                                             				-- [DataChangeDate]
						@iAudiltID,                                               			-- [AuditLogonID]
						Null                                                  				-- [ChangeFlag]
				FROM	BAFFInEmployees AS E
						INNER JOIN camEmployers AS ce 
							ON ce.[EmployerKey] = CAST(e.[mapEmployersID] AS VARCHAR)
						INNER JOIN BAFFInDependents AS d 
							ON d.[EmployeeSSN] = E.[SSN]
						INNER JOIN DataInBAFFCOBCoverage AS COB
							ON COB.[SSN] = E.[SSN]
						INNER JOIN DataInBAFFCOBCoverageAssignment AS COBA
							ON COBA.[COB_ID] = COB.[COB_ID]
				WHERE	COBA.[mapEmployersID] = @iEmpID
				AND		COBA.[mapJobsID] = @iJobId
				AND		(E.[ErrorFlag] IS NULL)
				AND		(D.[ErrorFlag] IS NULL)
				AND		(COBA.[ErrorFlag] IS NULL)
				AND		(COB.[ErrorFlag] IS NULL)
				)


		IF @@ERROR != 0
			BEGIN
				ROLLBACK TRANSACTION Populate_DC_Trans

				SET @iErrNo = 3

				GOTO ERRORHANDLER
			END
	END
	

COMMIT TRANSACTION Populate_DC_Trans


RETURN


ERRORHANDLER:
	SELECT @vcMsg =
		CASE @iErrNo
			WHEN 1 THEN 'Cannot DELETE records from AppDependentCoverage table.'
			
			WHEN 2 THEN 'Cannot INSERT records into AppDependentCoverage table.'
			
			WHEN 3 THEN 'Cannot INSERT records into DependentCOBCoverage50 table.'
			
			ELSE 'Encountered unknown error.'
		END
		
	RAISERROR(@vcMsg, 16, 1)
	
	RETURN



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

