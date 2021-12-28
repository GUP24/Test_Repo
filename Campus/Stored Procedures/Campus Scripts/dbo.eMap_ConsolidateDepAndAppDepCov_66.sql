   
if exists (select * from sysobjects where id = object_id(N'[dbo].[eMap_ConsolidateDepAndAppDepCov_66]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[eMap_ConsolidateDepAndAppDepCov_66]
GO

CREATE PROCEDURE [dbo].[eMap_ConsolidateDepAndAppDepCov_66] 
					(
						@RunDate 			smallDatetime,  
						@EmployersID 		int,
						@intJobsID			int,
						@intIncludePending	int = 0
					) 
											
AS

/***************************************************************************************************************
Name:		eMap_ConsolidateDepAndAppDepCov	
Created By:	Christopher Richards
Date:		5/7/01

Purpose:	This will consolidate the DependentCoverage and AppDependentCoverage into one 
			table ConsolidatedPerCoverage.  It will take approved coverage records
			that have not been syncronized, 

Input Vars:
			@RunDate 	Date 	The CutOff Date that you don't want coverage records begin dates after
			@EmployersID 	Int 	EmployersID
 		
History:
11/7/2001	Christopher Richards	
			Added Second Insert into TempDistinct Table to accomidate if NULL
			Save Orders are in the Group
			--It will take records with a save order over ones without.
					
5/10/2002	Christopher Richards
			Made the SP and the Tables Campus 4.0 Compliant
					
03/25/2003	Hung Bui
			Made the SP and the Tables Campus 5.0 Compliant

5/21/2004	Nathan Johnson
			Changed "INSERT INTO ConsolidatedDepCoverage SELECT * FROM DependentCoverage"
			to explicitly list the columns from 5.0 DependentCoverage (for 5.5).
02/04/2005	Thuy Bui				Only pull data for the EmployersID passed in

03/17/2005	Nathan Johnson	
			Added 'mapJobsID' parameter, for inserting into the Consolidated Table.
			Changed the 'delete' statement to only delete for the current Job.
			
06/09/2005	Thuy Bui				6.6

06/14/2005	Thuy Bui				add SELECT DISTINCT to the query 

12/21/2007	Richard Collins			Added ProductsID, OptionsID to Consolidated Dependent Coverage table
***************************************************************************************************************/


SET NOCOUNT ON

DECLARE	@intError		int

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @DependentCoveragesID int
DECLARE @TempRundate Smalldatetime
DECLARE	@intApp1Flag		int
DECLARE	@intApp2Flag		int

/*
	DECLARE	@RunDate 			smallDatetime
	DECLARE	@EmployersID 		int
	DECLARE	@intJobsID			int
	DECLARE	@intIncludePending	int
	
	SET		@RunDate 			= 'mm/dd/yyyy'
	SET		@EmployersID		= xxx
	SET		@intJobsID 			= xxx
	SET		@intIncludePending	= 0
*/

Set @TempRunDate = DateAdd(d, 1, @Rundate)
SET	@intApp1Flag = 1
SET	@intApp2Flag = 1

--See if we should include pending Records
IF	@intIncludePending = 1
	SET	@intApp2Flag = 2


/**********************************************
Clear the Table
**********************************************/
DELETE
FROM 	ConsolidatedDepCoverage
WHERE 	mapJobsID = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


/**********************************************
Create the Temp Tables
**********************************************/
CREATE TABLE [#TempAppDependentCoverage] 
	(
	[AppDepRecordID] [int] NOT NULL ,
	[DependentCoveragesID] [int] NOT NULL ,
	[DependentsID] [int] NOT NULL ,
	[PersonsCoverageID] [int] NOT NULL ,
	[EmployersID] [int] NOT NULL ,
	[ProductStartDate] [smalldatetime] NULL ,
	[CoverageBeginDate] [smalldatetime] NOT NULL ,
	[CoverageChangeDate] [smalldatetime] NOT NULL ,
	[CoverageEndDate] [smalldatetime] NULL ,
	[TerminationAssignmentDate] [smalldatetime] NULL ,
	[PseudoSSN] [varchar] (15) NULL ,
	[eeElectionTypeID] [int] NOT NULL ,
	[eeEventID] [int] NOT NULL ,
	[EventDate] [smalldatetime] NOT NULL ,
	[PCPName1] [varchar] (100) NULL ,
	[PCPName2] [varchar] (100) NULL ,
	[EstPCP1Patient] [tinyint] NOT NULL ,
	[EstPCP2Patient] [tinyint] NOT NULL ,
	[AssignmentDate] [smalldatetime] NOT NULL ,
	[OverageCoverageFlag] [tinyint] NOT NULL ,
	[EmployerKey] [varchar] (30) NULL ,
	[eeApprovalFlagID] [int] NOT NULL ,
	[ApprovedBy] [varchar] (50) NULL ,
	[ApprovalDate] [smalldatetime] NULL ,
	[RejectionReason] [varchar] (255) NULL ,
	[ProofDocument] [varchar] (100) NULL ,
	[ProofSubmissionDate] [smalldatetime] NULL ,
	[SaveOrder] [int] NOT NULL ,
	[PriorCoverageMonth] [int] NULL ,
	[ReasonID] [int] NULL ,
	[ReasonText] [varchar] (256) NULL ,
	[AppPersonRecordID] [int] NULL ,
	[DataChangeDate] [smalldatetime] NOT NULL ,
	[AuditLogonID] [int] NOT NULL ,
	[ProductsID] [int] NOT NULL,
	[OptionsID] [int] NOT NULL,
	[eeCoverageLevelsID] [int] NULL,
	[CarrierStartDate] [smalldatetime] NULL,
	[CarrierTerminationDate] [smalldatetime] NULL,
	[ProdOptCovTerminationDate] [smalldatetime] NULL
	)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


CREATE TABLE [#TmpConsolidated1] 
	(
	[DependentCoveragesID] [int] NOT NULL ,
	[DependentsID] [int] NOT NULL ,
	[PersonsCoverageID] [int] NOT NULL ,
	[EmployersID] [int] NOT NULL ,
	[ProductStartDate] [smalldatetime] NULL ,
	[CoverageBeginDate] [smalldatetime] NOT NULL ,
	[CoverageChangeDate] [smalldatetime] NOT NULL ,
	[CoverageEndDate] [smalldatetime] NULL ,
	[TerminationAssignmentDate] [smalldatetime] NULL ,
	[PseudoSSN] [varchar] (15) NULL ,
	[eeElectionTypeID] [int] NOT NULL ,
	[eeEventID] [int] NOT NULL ,
	[EventDate] [smalldatetime] NOT NULL ,
	[PCPName1] [varchar] (100) NULL ,
	[PCPName2] [varchar] (100) NULL ,
	[EstPCP1Patient] [tinyint] NOT NULL ,
	[EstPCP2Patient] [tinyint] NOT NULL ,
	[AssignmentDate] [smalldatetime] NOT NULL ,
	[OverageCoverageFlag] [tinyint] NOT NULL ,
	[PriorCoverageMonth] [int] NULL ,
	[ReasonID] [int] NULL ,
	[ReasonText] [varchar] (256) NULL ,
	[EmployerKey] [varchar] (30) NULL ,
	[DataChangeDate] [smalldatetime] NOT NULL ,
	[AuditLogonID] [int] NOT NULL ,
	[ProductsID] [int] NOT NULL,
	[OptionsID] [int] NOT NULL,	
	[eeCoverageLevelsID] [int] NULL,
	[CarrierStartDate] [smalldatetime] NULL,
	[CarrierTerminationDate] [smalldatetime] NULL,
	[ProdOptCovTerminationDate] [smalldatetime] NULL
	)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END


CREATE TABLE #TempAppDependentCoverageDistinct 
		(
		DependentCoveragesID int, 
		SaveOrder int
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END


/**********************************************
Insert the records into the Temp Table
**********************************************/
-- SaveOrder IS NOT NULL
INSERT 	INTO #TempAppDependentCoverageDistinct

SELECT 	DISTINCT
		DependentCoveragesID, 
		MAX(SaveOrder)
FROM 	AppDependentCoverage
WHERE	EmployersID = @EmployersID
AND		eeApprovalFlagID IN (@intApp1Flag, @intApp2Flag)
AND 	CoverageChangeDate < @temprundate
AND 	SaveOrder IS NOT NULL
GROUP BY 	
		DependentCoveragesID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 5

		GOTO ERRORHANDLER
	END


-- SaveOrder IS NULL
INSERT 	INTO #TempAppDependentCoverageDistinct

SELECT 	DISTINCT
		DependentCoveragesID, 
		SaveOrder
FROM 	AppDependentCoverage
WHERE	EmployersID = @EmployersID
AND		eeApprovalFlagID IN (@intApp1Flag, @intApp2Flag)
AND 	CoverageChangeDate < @temprundate
AND 	SaveOrder IS NULL
AND 	DependentCoveragesID NOT IN 
		(
			Select 	DependentCoveragesID
			FROM 	#TempAppDependentCoverageDistinct
		)
GROUP BY 	
		DependentCoveragesID,
		SaveOrder


IF @@ERROR != 0 
	BEGIN
		SET @intError = 6

		GOTO ERRORHANDLER
	END


INSERT	INTO #TempAppDependentCoverage
		(
		[AppDepRecordID],
		[DependentCoveragesID],
		[DependentsID],
		[PersonsCoverageID],
		[EmployersID],
		[ProductStartDate],
		[CoverageBeginDate],
		[CoverageChangeDate],
		[CoverageEndDate],
		[TerminationAssignmentDate],
		[PseudoSSN],
		[eeElectionTypeID],
		[eeEventID],
		[EventDate],
		[PCPName1],
		[PCPName2],
		[EstPCP1Patient],
		[EstPCP2Patient],
		[AssignmentDate],
		[OverageCoverageFlag],
		[EmployerKey],
		[eeApprovalFlagID],
		[ApprovedBy],
		[ApprovalDate],
		[RejectionReason],
		[ProofDocument],
		[ProofSubmissionDate],
		[SaveOrder],
		[PriorCoverageMonth],
		[ReasonID],
		[ReasonText],
		[AppPersonRecordID],
		[DataChangeDate],
		[AuditLogonID],
		[ProductsID],
		[OptionsID],
		[eeCoverageLevelsID],
		[CarrierStartDate],
		[CarrierTerminationDate],
		[ProdOptCovTerminationDate]
		)
SELECT 	DISTINCT
		ADC.[AppDepRecordID],
		ADC.[DependentCoveragesID],
		ADC.[DependentsID],
		ADC.[PersonsCoverageID],
		ADC.[EmployersID],
		ADC.[ProductStartDate],
		ADC.[CoverageBeginDate],
		ADC.[CoverageChangeDate],
		ADC.[CoverageEndDate],
		ADC.[TerminationAssignmentDate],
		ADC.[PseudoSSN],
		ADC.[eeElectionTypeID],
		ADC.[eeEventID],
		ADC.[EventDate],
		ADC.[PCPName1],
		ADC.[PCPName2],
		ADC.[EstPCP1Patient],
		ADC.[EstPCP2Patient],
		ADC.[AssignmentDate],
		ADC.[OverageCoverageFlag],
		ADC.[EmployerKey],
		ADC.[eeApprovalFlagID],
		ADC.[ApprovedBy],
		ADC.[ApprovalDate],
		ADC.[RejectionReason],
		ADC.[ProofDocument],
		ADC.[ProofSubmissionDate],
		ADC.[SaveOrder],
		ADC.[PriorCoverageMonth],
		ADC.[ReasonID],
		ADC.[ReasonText],
		ADC.[AppPersonRecordID],
		ADC.[DataChangeDate],
		ADC.[AuditLogonID],
		ADC.[ProductsID],
		ADC.[OptionsID],
		ADC.[eeCoverageLevelsID],
		ADC.[CarrierStartDate],
		ADC.[CarrierTerminationDate],
		ADC.[ProdOptCovTerminationDate]
FROM 	AppDependentCoverage ADC
		INNER JOIN #TempAppDependentCoverageDistinct TADC	ON 	ADC.DependentCoveragesID 	= 	TADC.DependentCoveragesID 
															AND ADC.SaveOrder 				= 	TADC.SaveOrder
WHERE	ADC.[EmployersID] = @EmployersID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 7

		GOTO ERRORHANDLER
	END


/**********************************************************
Insert the records into the consolidated table
**********************************************************/
INSERT 	INTO ConsolidatedDepCoverage  
		(
		[mapJobsID],
		[DependentCoveragesID],
		[DependentsID],
		[PersonsCoverageID],
		[EmployersID],
		[ProductStartDate],
		[CoverageBeginDate],
		[CoverageChangeDate],
		[CoverageEndDate],
		[TerminationAssignmentDate],
		[PseudoSSN],
		[eeElectionTypeID],
		[eeEventID],
		[EventDate],
		[PCPName1],
		[PCPName2],
		[EstPCP1Patient],
		[EstPCP2Patient],
		[AssignmentDate],
		[OverageCoverageFlag],
		[PriorCoverageMonth],
		[ReasonID],
		[ReasonText],
		[EmployerKey],
		[DataChangeDate],
		[AuditLogonID],
		[ProductsID],
		[OptionsID],
		[eeCoverageLevelsID],
		[CarrierStartDate],
		[CarrierTerminationDate],
		[ProdOptCovTerminationDate]
		)

SELECT 	DISTINCT
		@intJobsID,
		DC.[DependentCoveragesID],
		DC.[DependentsID],
		DC.[PersonsCoverageID],
		DC.[EmployersID],
		DC.[ProductStartDate],
		DC.[CoverageBeginDate],
		DC.[CoverageChangeDate],
		DC.[CoverageEndDate],
		DC.[TerminationAssignmentDate],
		DC.[PseudoSSN],
		DC.[eeElectionTypeID],
		DC.[eeEventID],
		DC.[EventDate],
		DC.[PCPName1],
		DC.[PCPName2],
		DC.[EstPCP1Patient],
		DC.[EstPCP2Patient],
		DC.[AssignmentDate],
		DC.[OverageCoverageFlag],
		DC.[PriorCoverageMonth],
		DC.[ReasonID],
		DC.[ReasonText],
		DC.[EmployerKey],
		DC.[DataChangeDate],
		DC.[AuditLogonID],
		DC.[ProductsID],
		DC.[OptionsID],
		DC.[eeCoverageLevelsID],
		DC.[CarrierStartDate],
		DC.[CarrierTerminationDate],
		DC.[ProdOptCovTerminationDate]
FROM	DependentCoverage AS DC
		INNER JOIN PersonCoverage AS PC	ON	PC.[EmployersID]		=	DC.[EmployersID]
										AND	PC.[PersonsCoverageID]	=	DC.[PersonsCoverageID]
WHERE	DC.[EmployersID] = @EmployersID
AND		DC.[CoverageChangeDate] < @temprundate


IF @@ERROR != 0 
	BEGIN
		SET @intError = 8

		GOTO ERRORHANDLER
	END


INSERT	INTO #TmpConsolidated1
		(
		[DependentCoveragesID],
		[DependentsID],
		[PersonsCoverageID],
		[EmployersID],
		[ProductStartDate],
		[CoverageBeginDate],
		[CoverageChangeDate],
		[CoverageEndDate],
		[TerminationAssignmentDate],
		[PseudoSSN],
		[eeElectionTypeID],
		[eeEventID],
		[EventDate],
		[PCPName1],
		[PCPName2],
		[EstPCP1Patient],
		[EstPCP2Patient],
		[AssignmentDate],
		[OverageCoverageFlag],
		[PriorCoverageMonth],
		[ReasonID],
		[ReasonText],
		[EmployerKey],
		[DataChangeDate],
		[AuditLogonID],
		[ProductsID],
		[OptionsID],		
		[eeCoverageLevelsID],
		[CarrierStartDate],
		[CarrierTerminationDate],
		[ProdOptCovTerminationDate]
		)

SELECT 	DISTINCT
		[DependentCoveragesID],
		[DependentsID],
		[PersonsCoverageID],
		[EmployersID],
		[ProductStartDate],
		[CoverageBeginDate],
		[CoverageChangeDate],
		[CoverageEndDate],
		[TerminationAssignmentDate],
		[PseudoSSN],
		[eeElectionTypeID],
		[eeEventID],
		[EventDate],
		[PCPName1],
		[PCPName2],
		[EstPCP1Patient],
		[EstPCP2Patient],
		[AssignmentDate],
		[OverageCoverageFlag],
		[PriorCoverageMonth],
		[ReasonID],
		[ReasonText],
		[EmployerKey],
		[DataChangeDate],
		[AuditLogonID],
		[ProductsID],
		[OptionsID],
		[eeCoverageLevelsID],
		[CarrierStartDate],
		[CarrierTerminationDate],
		[ProdOptCovTerminationDate]
FROM	#TempAppDependentCoverage 
WHERE	eeApprovalFlagID IN (@intApp1Flag, @intApp2Flag)
AND		CoverageChangeDate < @temprundate 
AND		(
			(
				[PersonsCoverageID] IN
					(
						SELECT	DISTINCT 
								[PersonsCoverageID]
						FROM	PersonCoverage 
						WHERE	[EmployersID] = @EmployersID
					)
			)  
			OR
			(
				[PersonsCoverageID] IN
					(
					SELECT 	DISTINCT 
							[PersonsCoverageID]
					FROM	AppPersonCoverage 
					WHERE	[Employersid] = @EmployersID
					)
			)
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 9

		GOTO ERRORHANDLER
	END


DELETE	CDC
FROM	ConsolidatedDepCoverage AS CDC
		INNER JOIN #TmpConsolidated1 AS t	ON	t.[EmployersID]				=	CDC.[EmployersID]
											AND	t.[DependentCoveragesID]	=	CDC.[DependentCoveragesID]
AND		CDC.[EmployersID] = @EmployersID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 10

		GOTO ERRORHANDLER
	END


INSERT	INTO ConsolidatedDepCoverage 
		(
		[mapJobsID],
		[DependentCoveragesID],
		[DependentsID],
		[PersonsCoverageID],
		[EmployersID],
		[ProductStartDate],
		[CoverageBeginDate],
		[CoverageChangeDate],
		[CoverageEndDate],
		[TerminationAssignmentDate],
		[PseudoSSN],
		[eeElectionTypeID],
		[eeEventID],
		[EventDate],
		[PCPName1],
		[PCPName2],
		[EstPCP1Patient],
		[EstPCP2Patient],
		[AssignmentDate],
		[OverageCoverageFlag],
		[PriorCoverageMonth],
		[ReasonID],
		[ReasonText],
		[EmployerKey],
		[DataChangeDate],
		[AuditLogonID],
		[ProductsID],
		[OptionsID],		
		[eeCoverageLevelsID],
		[CarrierStartDate],
		[CarrierTerminationDate],
		[ProdOptCovTerminationDate]
		)

SELECT 	DISTINCT
		@intJobsID,
		[DependentCoveragesID],
		[DependentsID],
		[PersonsCoverageID],
		[EmployersID],
		[ProductStartDate],
		[CoverageBeginDate],
		[CoverageChangeDate],
		[CoverageEndDate],
		[TerminationAssignmentDate],
		[PseudoSSN],
		[eeElectionTypeID],
		[eeEventID],
		[EventDate],
		[PCPName1],
		[PCPName2],
		[EstPCP1Patient],
		[EstPCP2Patient],
		[AssignmentDate],
		[OverageCoverageFlag],
		[PriorCoverageMonth],
		[ReasonID],
		[ReasonText],
		[EmployerKey],
		[DataChangeDate],
		[AuditLogonID],
		[ProductsID],
		[OptionsID],		
		[eeCoverageLevelsID],
		[CarrierStartDate],
		[CarrierTerminationDate],
		[ProdOptCovTerminationDate]
FROM	#TmpConsolidated1


IF @@ERROR != 0 
	BEGIN
		SET @intError = 11

		GOTO ERRORHANDLER
	END


DROP TABLE #TempAppDependentCoverage
DROP TABLE #TempAppDependentCoverageDistinct
DROP TABLE #TmpConsolidated1


IF @@ERROR != 0 
	BEGIN
		SET @intError = 12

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
			WHEN 1 THEN 'Error There was a Problem Clear the Table ConsolidatedDepCoverage.'
			WHEN 2 THEN 'Error There was a Problem Create the Table TempAppDependentCoverage.'
			WHEN 3 THEN 'Error There was a Problem Create the Table TmpConsolidated1.'
			WHEN 4 THEN 'Error There was a Problem Create the Table TempAppDependentCoverageDistinct.'
			WHEN 5 THEN 'Error There was a Problem Inserting record into Table TempAppDependentCoverageDistinct.'
			WHEN 6 THEN 'Error There was a Problem Inserting record into Table TempAppDependentCoverageDistinct 2.'
			WHEN 7 THEN 'Error There was a Problem Inserting record into Table TempAppDependentCoverage.'
			WHEN 8 THEN 'Error There was a Problem Inserting record into Table ConsolidatedDepCoverage.'
			WHEN 9 THEN 'Error There was a Problem Inserting record into Table TmpConsolidated1.'
			WHEN 10 THEN 'Error There was a Problem Deleting record from Table ConsolidatedDepCoverage.'
			WHEN 11 THEN 'Error There was a Problem Inserting record into Table ConsolidatedDepCoverage 2.'
			WHEN 12 THEN 'Error There was a Problem Dropping the Tables.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO
