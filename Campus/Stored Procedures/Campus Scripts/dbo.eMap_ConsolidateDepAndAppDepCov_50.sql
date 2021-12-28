   
if exists (select * from sysobjects where id = object_id(N'[dbo].[eMap_ConsolidateDepAndAppDepCov]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[eMap_ConsolidateDepAndAppDepCov]
GO

CREATE PROCEDURE dbo.eMap_ConsolidateDepAndAppDepCov (
											@RunDate 			smallDatetime,  
											@EmployersID 		int,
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
			@RunDate 		Date 	The CutOff Date that you don't want coverage records begin dates after
			@EmployersID 	Int 	EmployersID
 		
History:
11/7/2001	Christopher Richards	Added Second Insert into TempDistinct Table to accomidate if NULL
					Save Orders are in the Group
					--It will take records with a save order over ones without.
					
5/10/2002	Christopher Richards
			Made the SP and the Tables Campus 4.0 Compliant
					
03/25/2003	Hung Bui
			Made the SP and the Tables Campus 5.0 Compliant
***************************************************************************************************************/


SET NOCOUNT ON

DECLARE @DependentCoveragesID int
DECLARE @TempRundate Smalldatetime
DECLARE	@intApp1Flag		int
DECLARE	@intApp2Flag		int

/*
	DECLARE	@RunDate 		smallDatetime
	DECLARE	@EmployersID 	int
 
	SET		@RunDate 			= '5/30/2002'
	SET		@EmployersID	= 1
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
	[AuditLogonID] [int] NOT NULL 
	)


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
	[AuditLogonID] [int] NOT NULL 
	)


CREATE TABLE #TempAppDependentCoverageDistinct 
		(
		DependentCoveragesID int, 
		SaveOrder int
		)

/**********************************************
Insert the records into the Temp Table
**********************************************/
INSERT 	INTO #TempAppDependentCoverageDistinct
SELECT 	DependentCoveragesID, 
		MAX(SaveOrder)
FROM 	AppDependentCoverage
--WHERE	eeApprovalFlagID = 1
WHERE	eeApprovalFlagID IN (@intApp1Flag, @intApp2Flag)
AND 	CoverageChangeDate < @temprundate
AND 	SaveOrder IS NOT NULL
GROUP 	BY 	DependentCoveragesID


INSERT 	INTO #TempAppDependentCoverageDistinct
SELECT 	DependentCoveragesID, 
		SaveOrder
FROM 	AppDependentCoverage
--WHERE	eeApprovalFlagID = 1
WHERE	eeApprovalFlagID IN (@intApp1Flag, @intApp2Flag)
AND 	CoverageChangeDate < @temprundate
AND 	SaveOrder IS NULL
AND 	DependentCoveragesID NOT IN 
					(
					Select 	DependentCoveragesID
					FROM 	#TempAppDependentCoverageDistinct
					)
GROUP 	BY 	DependentCoveragesID,
		SaveOrder

INSERT	INTO #TempAppDependentCoverage

SELECT 	ADC.[AppDepRecordID],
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
		ADC.[AuditLogonID] 
FROM 	AppDependentCoverage ADC
		INNER JOIN #TempAppDependentCoverageDistinct TADC
						ON 	ADC.DependentCoveragesID = TADC.DependentCoveragesID 
						AND ADC.SaveOrder = TADC.SaveOrder


/**********************************************************
Insert the records into the consolidated table
**********************************************************/
INSERT 	INTO ConsolidatedDepCoverage  
SELECT	* 
FROM	DependentCoverage 
WHERE	PersonsCoverageID IN 
				(
				SELECT	DISTINCT PersonsCoverageID 
				FROM	PersonCoverage 
				WHERE	Employersid = @EmployersID
				) 
AND		CoverageChangeDate <@temprundate



INSERT	INTO #TmpConsolidated1

SELECT	[DependentCoveragesID],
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
		[AuditLogonID] 
FROM	#TempAppDependentCoverage 
--WHERE	eeApprovalFlagID = 1 
WHERE	eeApprovalFlagID IN (@intApp1Flag, @intApp2Flag)
AND		CoverageChangeDate < @temprundate 
AND		(
			(
			PersonsCoverageID IN
				(
				SELECT	DISTINCT PersonsCoverageID 
				FROM	PersonCoverage 
				WHERE	Employersid = @EmployersID
				)
			)  
			or 
			(
			PersonsCoverageID IN
				(
				SELECT 	DISTINCT PersonsCoverageID 
				FROM	AppPersonCoverage 
				WHERE	Employersid = @EmployersID
				)
			)
		)


DELETE
FROM	ConsolidatedDepCoverage 
WHERE	DependentCoveragesID IN
				(
				SELECT	DependentCoveragesID 
				FROM	#TmpConsolidated1
				)

INSERT	INTO ConsolidatedDepCoverage 
SELECT	*
FROM	#TmpConsolidated1

DROP TABLE #TempAppDependentCoverage
DROP TABLE #TempAppDependentCoverageDistinct
DROP TABLE #TmpConsolidated1




GO

GRANT EXECUTE ON [dbo].[eMap_ConsolidateDepAndAppDepCov] TO eeMapper
GRANT EXECUTE ON [dbo].[eMap_ConsolidateDepAndAppDepCov] TO eeCampus
go
