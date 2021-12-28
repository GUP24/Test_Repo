Create Procedure stage.sp_JobLogic_Fortive_Workday
(
@intClientID		as int,
@intJobID			as int,
@intSystemID		as int,
@intJobRunLogID		as int,
@intTestMode		as int,
@intAuditMode		as int,
@intTrackChanges	as int
)
As
Begin

/******************************************************************
Purpose	:	This Proc will run job-specific logic for Thomson_Reuters 
JobID	:	6197 & 6248

Inputs	:	ClientID, JobID, TestMode, AuditMode, TrackChanges
Returns	:	None
Authors	:	Séamus Cunningham	11-September-2018
History	:	
Notes	:	FMLA, STD/LTD	
			Rewrite of Core Job logic
			Report Group 10 Only 
			(DataIOFMLPolicyHolderReportGroup.ShortName = 10) 

			Add Registoy Key ReportGroup10Only
*******************************************************************/
Declare @intError		int            
Declare @varMessage    varchar(255)                                                                    
Declare @varSPName    varchar(50)    
Declare @varStoredProc  varchar(200)                                         
Declare @varLogMsg		varchar(500)                                                                                 
Declare @vcRegValue		varchar(255)                                        
Declare @dteRunDate		DateTime                                                                   
Declare	@iRunLogId		Int
Declare @key     varchar(30)

/*
Declare	@intClientID		int
Declare	@intJobID			int
Declare	@intJobRunLogID		int
Declare	@intTestMode		int
Declare	@intAuditMode		int
Declare	@intTrackChanges	int

Set 	@intClientID		= 22028
SET		@intJobID 			= 6197
SET		@intJobRunLogID		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0
*/

Begin Try
Set @varStoredProc	= OBJECT_NAME(@@PROCID)

/******************************************************************
	Get RestoreArchiveFromLoadLogID
*******************************************************************/	
Set @varLogMsg = 'Get RestoreArchiveFromLoadLogID: '	

Exec sp_mapGetDBRegValue @intClientID, 
						@intJobID, 
						'RestoreArchiveFromLoadLogID',
						@vcRegValue OUTPUT
									
If (@vcRegValue Is Null)
Begin
	Set @iRunLogId = -1
End
Else
Begin
	Set @iRunLogId = Convert (Int, @vcRegValue)
End

Set @vcRegValue = NULL

Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@iRunLogId)
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************                                                                   
  Set Run Date                                                                                                      
*******************************************************************/ 
Set @varLogMsg = 'Set Run Date: '                                                                                                       
                    
Exec sp_mapGetDBRegValue @intClientID,                                         
      @intJobID,                                                                                                       
	  'JobRunDate',                                                                               
      @vcRegValue OUTPUT                                                                                                      
                                                
If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)    
Begin                                                            
 Set @dteRunDate = GetDate()                                                                                                      
End                                                                                                      
Else                                                                                            
Begin                                    
 Set @dteRunDate = Convert (DateTime, @vcRegValue)            
End     
                                          
SET @vcRegValue = NULL                                                                                                      

SET @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(8), @dteRunDate, 112)                                                                                                                             
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

--/******************************************************************                                                                   
--  Set ReportGroup10Only                                                                                                     
--*******************************************************************/ 
--Set @varLogMsg = 'Set Report Group10 Only'                                                                                                       

--Declare @ReportGroup10Only as int = 0
                    
--Exec sp_mapGetDBRegValue @intClientID,                                         
--      @intJobID,                                                                                                       
--	  'ReportGroup10Only',                                                                               
--      @vcRegValue OUTPUT    

--If (@vcRegValue Is Null)    
--Begin                                                            
-- Set @ReportGroup10Only = 0                                                                                                      
--End                                                                                                      
--Else                                                                                            
--Begin                                    
-- Set @ReportGroup10Only = 1                                               
--End                    
                                                    
--SET @vcRegValue = NULL                                                                                                      

--SET @varLogMsg = @varLogMsg + ': ' + Cast (@ReportGroup10Only as VarChar)
                                                                                                                             
--EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/***************************************************
Get Employee Information from TCSIndividualInfo  
***************************************************/
Set @varLogMsg = 'Get Employee Information from TCSIndividualInfo'      

Select

	Ev.EventID
	,EMP.EmployeeID  
	--,TCS.EmployeeID
	,EMP.LastName													-- EMPLOYEE LAST				(Field3)
	,EMP.FirstName													-- EMPLOYEE FIRST				(Field4)
	,TCS.WorkLocationJurisdictionCode								-- WORK_STATE					(Field5)
	,EMP.TaxPayerID
	,ROW_NUMBER() OVER(PARTITION BY Ev.EventID,TCS.TaxpayerID ORDER BY TCS.BeginRowDate DESC) AS RowNumber
	
	,RG.ShortName as RG_ShortName
	,RG.LongName as RG_LongName
	

Into #EmployeeInfo
FROM DataIOFMLEvent Ev        
 
	JOIN DataIOFMLEmployee Emp                
	ON Emp.mapJobID   = Ev.mapJobID      
	AND emp.mapJobRunLogID = ev.mapJobRunLogID                                                                           
	And  Emp.PartyID   = Ev.EmployeePartyID    
	
  LEFT JOIN tcsIndividualInfo TCS
  ON TCS.mapJobID   = Ev.mapJobID  
  and TCS.TaxpayerID = EMP.TaxPayerID	
 
   LEFT JOIN DataIOFMLPolicyHolderReportGroup RG
   ON RG.mapJobID   = Emp.mapJobID 
   and RG.ReportGroupId = Emp.ReportGroupId

where
	Ev.MapJobID = @intJobID 
	-- and RG.ShortName = 10  

Set @varLogMsg = @varLogMsg + ' - Record Count: ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/***************************************************
REMOVED 2020 split to new policy number
Delete Employee Information from #EmployeeInfo (By Report Group)   
***************************************************/
--Set @varLogMsg = 'Delete Employee Information from #EmployeeInfo (By Report Group)  '      

--if isnull(@ReportGroup10Only,0) = 0 Begin 
--	Delete from #EmployeeInfo Where isnull(RG_ShortName,'') = 10
--End Else Begin
--	Delete from #EmployeeInfo Where isnull(RG_ShortName,'') <> 10
--End

--Set @varLogMsg = @varLogMsg + ' - Record Count: ' + Cast (@@RowCount As VarChar(10))
--Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/***************************************************
Get Latest Reduced Hours  
***************************************************/
Set @varLogMsg = 'Get Latest Reduced Hours'  

select Distinct 
	Ev.EventID,	
	Max(Lv.PeriodID) as PeriodID

into #LatestReducedLeaves
From DataIOFMLEvent Ev

	JOIN DataIOFMLLeave Lv           
	ON Lv.mapJobID = Ev.mapJobID                                                                   
	AND Lv.EventID = Ev.EventID  

	Join DataIOFMLLeaveProtectionStatus LPPS		 
	On Lv.mapJobId = LPPS.mapJobId
	And Lv.EventID  = LPPS.EventID
	And Lv.PeriodID = LPPS.PeriodID

	Left Join DataIOFMLRefLeaveProtectionType LPT  
	ON LPT.mapJobID = LPPS.mapJobId     
	And LPT.mapJobRunLogID = lpps.mapjobrunlogid      
	And LPT.ProtectionTypeID = LPPS.ProtectionTypeID   

	Left Join DataIOFMLRefProtectionStatusReason LPSR
	on 	LPSR.mapJobID = LPPS.mapJobID  
	and LPSR.ID = LPPS.ProtectionStatusReasonID
	and LPSR.StatusID = LPPS.ProtectionStatusID
	 
where 
	Ev.MapJobID = @intJobID  
	and Lv.CurrentStatus = 'APPROVED'						/*Approved Leave*/
	and Lv.PeriodTypeCode = 'RED'							/*Reduced Leave*/
	and LPPS.ProtectionStatusDescription Like 'APPROVED%'		/*Approved Protection*/

Group by Ev.EventID

Select 
	Lv.EventID,		
	Lv.PeriodID,
	Lv.HoursPerWeekScheduledOffQuantity			as REDUCED_HOURS
into #ReducedHours 
From DataIOFMLLeave Lv           
	
--	JOIN #LatestReducedLeaves RL
--	ON RL.EventID = Lv.EventID  
--	And RL.PeriodID = Lv.PeriodID 

Where
	Lv.MapJobID = @intJobID
	
Set @varLogMsg = @varLogMsg + ' - Record Count: ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/***************************************************
Get Last Reported Closed EndDates - Used to track ReOpen
***************************************************/
Set @varLogMsg = 'Get Last Reported Closed EndDates - Used to track ReOpen'  

Select KeyField1 as EventID, Max(CAst(Field10 as Date)) as EndDate
Into #LastReportedClosed
From ArchiveDataIOGenericFMLAHistory
Where MapJobID = @intJobID
and MapArchiveisCurrent =1 
and KeyField3 Like '%Closed%'
and mapErrorCode is null
Group by KeyField1

Set @varLogMsg = @varLogMsg + ' - Record Count: ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/***************************************************
Get STD Claim - Approved (BAS DATA)
***************************************************/

Set @varLogMsg = 'Get STD Claim - Approved (BAS DATA)'  

		    Select Distinct
				Lv.mapJobID,
                Lv.EventID,
                Lv.PeriodID,
                Max (STD.ClaimID) as ClaimID,
                Max (Case  When CS.ClaimId Is Not Null And CLI.ClaimId Is Not Null  Then 'Approved' Else Lv.CurrentStatus End) As LeaveStatus
			into #STDClaim
            From DataIOFMLLeave Lv
     Inner Join DataIOFMLEvent Ev
                  On    Ev.mapJobId = Lv.mapJobId
                  And Ev.EventId = Lv.EventId
            Inner Join DataIOFMLEventSTDClaim STD
                  On    STD.mapJobId = Lv.mapJobId
                  And   STD.EventId = Lv.EventId
            Inner Join DataIOFMLRefLeaveClassification CL
                  On    CL.mapJobId = Lv.mapJobId
                  And CL.ClassificationID = Lv.ClassificationID
            Inner Join DataIOClaim CLM
                  On    CLM.mapjobid = Lv.mapJobId
                  And   CLM.ClaimId = STD.ClaimId
            Left Join dataioclaimstatus CS
                  On    CS.mapjobid = Lv.mapJobId
                  And   CS.ClaimId = STD.ClaimId
                  And CS.BeginRowDate <= Lv.EndDate
                  And CS.EndRowDate >= Lv.BeginDate
                  And CS.ClaimStatusTypeCode     = 'PAYINP'
            Left Join DataIOClaimantInfo CLI
                  On    CLI.mapJobID = STD.mapJobID
                  And   CLI.ClaimID = STD.ClaimID
                  And CLI.DisabilityCertifyEndDate >= Lv.EndDate
            Where Lv.mapJobID = @intJobID
                  And CL.LongDescription Like '%STD%'
                  And CLM.AdminAreaCode In ('STD','SIS')
            Group By
				Lv.mapJobID,
                Lv.EventID,
                Lv.PeriodID 

Set @varLogMsg = @varLogMsg + ' - Record Count: ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


/***************************************************
Get STD Claim - Closed and MAX duration reached (BAS DATA) 
***************************************************/

Set @varLogMsg = 'Get STD Claim - Closed and MAX duration reached (BAS DATA) '  

Select Distinct
	Lv.mapJobID,
    Lv.EventID,
    Lv.PeriodID,
    Max (STD.ClaimID) as ClaimID,
	Max (CLM.SubscriberID) as SubscriberID,
    Max (Case  When CS.ClaimId Is Not Null And CLI.ClaimId Is Not Null  Then 'Approved' Else Lv.CurrentStatus End) As LeaveStatus

into #STD_MAXED

From DataIOFMLLeave Lv
Inner Join DataIOFMLEvent Ev
        On    Ev.mapJobId = Lv.mapJobId
        And Ev.EventId = Lv.EventId
Inner Join DataIOFMLEventSTDClaim STD
        On    STD.mapJobId = Lv.mapJobId
        And   STD.EventId = Lv.EventId
Inner Join DataIOFMLRefLeaveClassification CL
        On    CL.mapJobId = Lv.mapJobId
        And CL.ClassificationID = Lv.ClassificationID
Inner Join DataIOClaim CLM
        On    CLM.mapjobid = Lv.mapJobId
        And   CLM.ClaimId = STD.ClaimId

Inner Join  DataIOclaimstatus CS						
        On  CS.mapjobid = Lv.mapJobId
        And CS.ClaimId = STD.ClaimId
		AND CS.ClaimStatusEventCode = 'CL' 
		AND CS.EndRowDate = '9999-12-31 23:59:59.990'
		And CS.ClaimStatusTypeCode  in ('TERM')
--		And CS.ClaimStatusTypeCode  in ('TERM', 'PAYINP', 'ADVPAY')
		AND CS.ClaimStatusReasonCode = '183'

Left Join DataIOClaimantInfo CLI
        On  CLI.mapJobID = STD.mapJobID
        And CLI.ClaimID = STD.ClaimID
        And CLI.DisabilityCertifyEndDate >= Lv.EndDate
		
Where Lv.mapJobID = @intJobID
        And CL.LongDescription Like '%STD%'
        And CLM.AdminAreaCode In ('STD','SIS')

Group By
	Lv.mapJobID,
    Lv.EventID,
    Lv.PeriodID, 
	CLM.SubscriberID

Set @varLogMsg = @varLogMsg + ' - Record Count: ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/***************************************************
Get LTD Claim - Approved (BAS DATA)
***************************************************/
Set @varLogMsg = 'Get LTD Claim - Approved (BAS DATA)'  

Select Distinct
				CL.mapJobID,
                Replace (Me.SSN,'-','') As SSN,
                CLI.LastWorkDate,
				CL.ClaimID,
                'APPROVED' as LTD_Status,
				EI.EventID,
				CLI.DisabilityBeginDate,
				ISNULL(DATEADD(DAY,1,LTD.UserEliminationPeriodEndDate),DATEADD(DAY,1,LTD.PlanEliminationPeriodEndDate)) as EliminationPeriodEndDate
Into #TmpLTDClaims
From DataIOClaim CL
Inner Join DataIOClaimantInfo CLI
   On  CLI.SubscriberID = CL.SubscriberID
                And CLI.ClaimID = CL.ClaimID
                And CLI.mapJobID = CL.mapJobID
Inner Join DataIOMember ME
      On  ME.SubscriberID = CL.SubscriberID
                And ME.mapJobID = CL.mapJobID
Inner JOIN DataIOLTDClaimCoverage LTD        
		  On CL.ClaimID = LTD.ClaimID    
		  AND CL.mapJobID = LTD.mapJobID

Left Join DataIOClaimStatus CS
        On    CS.mapjobid = CL.mapJobId
        And   CS.ClaimId = LTD.ClaimId
 
Join #EmployeeInfo EI
	ON  Replace (Me.SSN,'-','') = EI.TaxPayerID

Where CL.mapJobID = @intJobID
                And CL.AdminAreaCode = 'LTD'
				AND (ClaimStatusTypeCode = 'Advpay' or ClaimStatusTypeCode = 'PAYINP') 

Set @varLogMsg = @varLogMsg + ' - Record Count: ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/***************************************************
Get LTD Claim - Pending (BAS DATA)
***************************************************/

Select DISTINCT 

	CL.mapJobID,
	CL.ClaimID, 
	CL.AdminAreaCode, 

	ISNULL(DATEADD(DAY,1,LTD.UserEliminationPeriodEndDate),DATEADD(DAY,1,LTD.PlanEliminationPeriodEndDate)) as EliminationPeriodEndDate,

	MEM.SubscriberID,
	RTRIM(MEM.NameLast) as NameLast,
	RTRIM(MEM.NameFirst) as NameFirst

Into #LTD_Pending 

From DataIOClaim CL 
 
	INNER JOIN  DataIOLTDClaimCoverage LTD              
	ON  CL.mapJobID = LTD.mapJobID
	AND CL.ClaimID = LTD.ClaimID   

	INNER JOIN DataIOClaimStatus CS              
	ON  CL.mapJobID = CS.mapJobID
	AND CL.ClaimID = CS.ClaimID    
	AND CS.ClaimStatusEventCode = 'OP' 
	AND CS.EndRowDate = '9999-12-31 23:59:59.990'

	INNER JOIN DataIOMember MEM            
    ON  CL.mapJobID = MEM.mapJobID  
	AND CL.MemberID = MEM.MemberID  
	
	Left Join #TmpLTDClaims LTD_A		/* Used to check Claim in not in the Approved LTD LIST */ 
	ON  LTD_A.mapJobID = CL.mapJobID  
	AND LTD_A.ClaimID = CL.ClaimID   

where 
	CL.mapJobID = @intJobID 
	AND CL.mapErrorCode IS NULL 
	AND LTD_A.ClaimID is Null       /* check Claim in not in the Approved LTD LIST */              


/***************************************************
Get Bereavement Leaves - Used for filtering out
***************************************************/
Set @varLogMsg = 'Get Bereavement Leaves' 

Select 
	Lv.mapJobID, 
	Lv.EventID, 
	Lv.PeriodID, 
	LPPS.ProtectionTypeID, 
	LPT.ShortDescription,	
	LPT.LongDescription, 
	LPPS.ProtectionStatusDescription 
into #Tmp_Bereavement
from DataIOFMLLeave Lv
Join DataIOFMLLeaveProtectionStatus LPPS		 
	On Lv.mapJobId = LPPS.mapJobId
	And Lv.EventID  = LPPS.EventID
	And Lv.PeriodID = LPPS.PeriodID
	And LPPS.ProtectionStatusDescription like '%APPROVED%'

Join DataIOFMLRefLeaveProtectionType LPT  
	ON LPT.mapJobID = LPPS.mapJobId     
	And LPT.mapJobRunLogID = lpps.mapjobrunlogid      
	And LPT.ProtectionTypeID = LPPS.ProtectionTypeID   
	And LPT.ShortDescription Like 'Bereavement%'
Where Lv.mapJobID = @intJobID 

Set @varLogMsg = @varLogMsg + ' - Record Count: ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/***************************************************
Get Leave Absence Type
***************************************************/

Set @varLogMsg = 'Get Leave Absence Type' 

select Distinct 
	Ev.EventID,	
	Lv.PeriodID,
	Lv.CurrentStatus as       CurrentLeaveStatus,
	Lv.PeriodTypeCode,

	RSN.CategoryDescription as RSN_CategoryDescription,
	RSN.ShortDescription	as RSN_ShortDescription,
	RSN.LongDescription		as RSN_LongDescription,
	RSN.ReportDescription	as RSN_ReportDescription,

	LPT.ShortDescription			as LP_ShortDescription, 
	LPT.LongDescription				as LP_LongDescription, 
	LPPS.ProtectionStatusDescription,
	LPSR.ShortDescription			as Staus_ShortDescription,	
	LPSR.LongDescription			as Staus_LongDescription,

	STDC.ClaimId, 
	STDC.LeaveStatus as STDCLaim_LeaveStatus,
		
	LTD.ClaimId as LTD_ClaimId,
	LTD.LTD_Status,
	
	CL.LongDescription as RefLC,

	CASE 
		When Lv.CurrentStatus = 'PENDING'																							THEN 'USA-Pending Leave'
		

		When STDC.LeaveStatus = 'Approved' THEN 'FTV_STD'

		--When STDC.LeaveStatus = 'Approved' and LPPS.ProtectionStatusDescription Like 'APPROVED%'  and Lv.PeriodTypeCode =  'FULL'		THEN 'FTV_STD'
		--When STDC.LeaveStatus = 'Approved' and LPPS.ProtectionStatusDescription Like 'APPROVED%'   and Lv.PeriodTypeCode =  'INT'		THEN 'FTV_STD'
		--When STDC.LeaveStatus = 'Approved' and LPPS.ProtectionStatusDescription Like 'APPROVED%'   and Lv.PeriodTypeCode =  'RED'		THEN 'FTV_STD'
		
		When LPT.ProtectionTypeID in (1487,1490,1572,1667) and LPPS.ProtectionStatusDescription Like 'APPROVED%' THEN 'FTV_CORP' 
		When LPT.ProtectionTypeID in (193) and LPPS.ProtectionStatusDescription Like 'APPROVED%' THEN 'FTV_MIL' 
		When LPT.ProtectionTypeID in (7,216,1486) and LPPS.ProtectionStatusDescription Like 'APPROVED%' THEN 'FTV_FMLA' 
		When LPT.ProtectionTypeID in (636,2175) and LPPS.ProtectionStatusDescription Like 'APPROVED%' THEN 'FTV_ADA' 
		When LPT.ProtectionTypeID in (1491) and LPPS.ProtectionStatusDescription Like 'APPROVED%' THEN 'FTV_PER' 
		When LPT.ProtectionJurisdictionTypeCode = 'ST' and LPPS.ProtectionStatusDescription Like 'APPROVED%' THEN 'FTV_STATE'								--??
		--'FTV_LTD' 
		When LPT.ProtectionTypeID in (1489) and LPPS.ProtectionStatusDescription Like 'APPROVED%' THEN 'FTV_FMLACLONE'

 		ELSE '>>>>> ' + LPT.ShortDescription 
	END as REF,

	CASE 

		When Lv.CurrentStatus = 'PENDING'																							THEN 'ZZ'
		
		When STDC.LeaveStatus = 'Approved' THEN 'FTV_STD'

		--When STDC.LeaveStatus = 'Approved' and LPPS.ProtectionStatusDescription Like 'APPROVED%' and Lv.PeriodTypeCode =  'FULL'	THEN 'BB'
		--When STDC.LeaveStatus = 'Approved' and LPPS.ProtectionStatusDescription Like 'APPROVED%' and Lv.PeriodTypeCode =  'RED'	THEN 'BB'
		--When STDC.LeaveStatus = 'Approved' and LPPS.ProtectionStatusDescription Like 'APPROVED%' and Lv.PeriodTypeCode =  'INT'	THEN 'BB'

		When Lv.PeriodTypeCode in ('FULL','RED') and LPT.ProtectionTypeID in (1487,1490,1572,1667) and LPPS.ProtectionStatusDescription Like 'APPROVED%' THEN 'CC' 
		When Lv.PeriodTypeCode in ('FULL','RED') and LPT.ProtectionTypeID in (193) and LPPS.ProtectionStatusDescription Like 'APPROVED%' THEN 'DD' 
		When Lv.PeriodTypeCode in ('FULL','RED') and LPT.ProtectionTypeID in (7,216,1486) and LPPS.ProtectionStatusDescription Like 'APPROVED%' THEN 'EE' 
		When Lv.PeriodTypeCode in ('FULL','RED') and LPT.ProtectionTypeID in (636,2175) and LPPS.ProtectionStatusDescription Like 'APPROVED%' THEN 'FF' 
		When Lv.PeriodTypeCode in ('FULL','RED') and LPT.ProtectionTypeID in (1491) and LPPS.ProtectionStatusDescription Like 'APPROVED%' THEN 'GG' 
		When Lv.PeriodTypeCode in ('FULL','RED') and LPT.ProtectionJurisdictionTypeCode = 'ST' and LPPS.ProtectionStatusDescription Like 'APPROVED%' THEN 'HH'								--??
		--'FTV_LTD' 
		When Lv.PeriodTypeCode in ('FULL','RED') and LPT.ProtectionTypeID in (1489) and LPPS.ProtectionStatusDescription Like 'APPROVED%' THEN 'II'

 		ELSE 'ZZ'
	END As OrderNum

	,Convert(VarChar(10),Cast(LV.BeginDate AS DATETIME),101)		AS FIRST_DAY_OF_LEAVE			              
	,Convert(VarChar(10),Cast(LV.EndDate AS DATETIME),101)       	AS ESTIMATED_LAST_DATE_OF_LEAVE	         
	,Convert(VarChar(10),Cast(EV.LastWorkDate AS DATETIME),101)		AS LAST_DAY_WORKED	
	 ,CASE 
		WHEN EV.RTWDateTypeCode = 'C'
		THEN Convert(VarChar(10),Cast(EV.RTWDate AS DATETIME),101)	                                                                 
		END															AS CONFIRMED_RTW_DATE

	,Case 
		When EV.OpenLeaveIndicatorCode = 'O' then 'Open'
		When EV.OpenLeaveIndicatorCode = 'C' then 'Closed'
		Else EV.OpenLeaveIndicatorCode End as OpenLeaveIndicatorCode


	,Lv.HoursPerWeekScheduledOffQuantity
	
into #T1
From DataIOFMLEvent Ev

Left JOIN DataIOFMLLeave Lv           
	ON Lv.mapJobID = Ev.mapJobID                                                                   
	AND Lv.EventID = Ev.EventID  

Left Join DataIOFMLLeaveProtectionStatus LPPS		 
	On Lv.mapJobId = LPPS.mapJobId
	And Lv.EventID  = LPPS.EventID
	And Lv.PeriodID = LPPS.PeriodID

Left  Join DataIOFMLRefLeaveClassification CL                                                            
  ON CL.mapJobId = Lv.mapJobId             
  AND CL.ClassificationID = Lv.ClassificationID

Left Join DataIOFMLRefLeaveProtectionType LPT  
	ON LPT.mapJobID = LPPS.mapJobId     
	And LPT.mapJobRunLogID = lpps.mapjobrunlogid      
	And LPT.ProtectionTypeID = LPPS.ProtectionTypeID   

Left Join DataIOFMLRefProtectionStatusReason LPSR
	on 	LPSR.mapJobID = LPPS.mapJobID  
	and LPSR.ID = LPPS.ProtectionStatusReasonID
	and LPSR.StatusID = LPPS.ProtectionStatusID

Left Join #STDClaim STDC 
	on STDC.mapJobID =  Ev.mapJobID 
	And Lv.EventID  = STDC.EventID
	And Lv.PeriodID = STDC.PeriodID

Left Join #TmpLTDClaims LTD
	On LTD.EventID = Ev.EventID
    And ABS (DateDiff (day,LTD.LastWorkDate,Ev.LastWorkDate)) < 7

Left Join DataIOFMLRefReasonForLeave RSN
	On	RSN.ID = Ev.ReasonForLeaveID
	And	RSN.mapJobID = Ev.mapJobId

Left Join #Tmp_Bereavement BREV 
	On Lv.mapJobId = BREV.mapJobId
	And Lv.EventID  = BREV.EventID
	And Lv.PeriodID = BREV.PeriodID

where Ev.MapJobID = @intJobID  
	and BREV.ProtectionStatusDescription is null
 
Order by Ev.EventID, Lv.PeriodID, OrderNum



-----------------------------------------
--  Get RowNumber by EventID - PeriodID 
-----------------------------------------
Select 
	Cast(Ta.FIRST_DAY_OF_LEAVE as Date) as OrderDate, 
	ROW_NUMBER() OVER(PARTITION BY Ta.EventID,Ta.PeriodID ORDER BY Ta.OrderNum ASC) AS RowNumber,
	Ta.EventID,	
	Ta.PeriodID,
	Ta.PeriodTypeCode,
	Ta.REF
	,Ta.RSN_ShortDescription
	,Ta.FIRST_DAY_OF_LEAVE
	,Ta.ESTIMATED_LAST_DATE_OF_LEAVE
	,Ta.LAST_DAY_WORKED
	,Ta.CONFIRMED_RTW_DATE
	,Ta.OpenLeaveIndicatorCode

	,Ta.LTD_ClaimId
	,Ta.LTD_Status
	,'' as WORK_RELATED_INDICATOR
	--,Case When RefLC Like '%WC%' then 'Y' Else 'N' End as WORK_RELATED_INDICATOR
into #T2
From #T1 Ta
Where OrderNum <> 'ZZ'
Order by Ta.EventID, cast(Ta.FIRST_DAY_OF_LEAVE as Date), Ta.PeriodID

-----------------------------------------
--  Get Grouping by Ref + Continous/non-continous
-----------------------------------------
Select
	T.*, 
	ROW_NUMBER() OVER(PARTITION BY T.EventID  ORDER BY Cast(T.FIRST_DAY_OF_LEAVE as Date), T.PeriodID ASC ) - 
	ROW_NUMBER() OVER(PARTITION BY T.EventID, 
	Case when T.PeriodTypeCode = 'RED'	Then Cast(T.PeriodID as Varchar) Else '' End + T.REF  + Case when Cont1.EventID is not null then 'Yes' Else cast(T.PeriodID as Varchar) End  
	+ Case when Cast(isnull(LRC.EndDate,'9999-12-31') as Date) < Cast(T.FIRST_DAY_OF_LEAVE as Date) Then 'ReOpen' Else '' End
	ORDER BY Cast(T.FIRST_DAY_OF_LEAVE as Date) ASC ) AS GroupNumber
into #T3
from #T2 T

	Left Join #LastReportedClosed LRC
		On LRC.EventID = T.EventID

	Left Join  #T2 as Cont1 On
		Cont1.EventID = T.EventID
	and Cont1.REF = T.REF
	and (
		Dateadd(day,1,Cast(Cont1.ESTIMATED_LAST_DATE_OF_LEAVE as Date)) = Cast(T.FIRST_DAY_OF_LEAVE as Date)
		or
		Dateadd(day,1,Cast(T.ESTIMATED_LAST_DATE_OF_LEAVE as Date)) = Cast(Cont1.FIRST_DAY_OF_LEAVE as Date)
		)
	and Cont1.RowNumber = 1
Where  T.RowNumber = 1		 
Order by T.EventID, T.OrderDate, T.PeriodID

-----------------------------------------
--  Get Final Output
-----------------------------------------
Select 
	
	T.EventID																as KeyField1, 
	Case
	 
		when T.PeriodTypeCode = 'FULL'	Then 'C'
		when T.PeriodTypeCode = 'INT'	Then 'I'    
		when T.PeriodTypeCode = 'RED'	Then 'R' 
		Else T.PeriodTypeCode End + '-' + T.REF								as KeyField2,

	Cast(Min(T.PeriodID) as Varchar) + '-' + T.OpenLeaveIndicatorCode		as KeyField3,

	Rtrim(isnull(EI.EmployeeID,'')) as EmployeeID,	
	EI.TaxPayerID,
	EI.LastName,
	EI.FirstName,
	EI.WorkLocationJurisdictionCode,
	T.EventID, 
	Min(T.PeriodID) as PeriodID, 

	Case 
		when T.PeriodTypeCode = 'FULL'	Then 'C'
		when T.PeriodTypeCode = 'INT'	Then 'I'    
		when T.PeriodTypeCode = 'RED'	Then 'R' 
	Else T.PeriodTypeCode End as PeriodTypeCode,
	 
	T.REF, 
	T.RSN_ShortDescription,

	max(LTD_ClaimId) as LTD_ClaimId,
	Min(Cast(T.FIRST_DAY_OF_LEAVE as Date)) as FIRST_DAY_OF_LEAVE , 
	Max(Cast(T.ESTIMATED_LAST_DATE_OF_LEAVE as Date)) as ESTIMATED_LAST_DATE_OF_LEAVE, 
	Max(Cast(T.LAST_DAY_WORKED as Date)) as LAST_DAY_WORKED,
	Max(T.CONFIRMED_RTW_DATE) 	AS CONFIRMED_RTW_DATE, 
	
	T.OpenLeaveIndicatorCode as Status, 
	Max(RH.REDUCED_HOURS) as REDUCED_HOURS,
	T.WORK_RELATED_INDICATOR

into #T4
From #T3 T

Left Join #ReducedHours RH
	ON RH.EventID = T.EventID  
	And RH.PeriodID = T.PeriodID 

Join #EmployeeInfo EI
	ON EI.EventID = T.EventID 

Where 
	T.RowNumber = 1
	and not (REF = 'USA-Short Term Disability' and PeriodTypeCode = 'INT')

Group by 	T.RSN_ShortDescription,EI.EmployeeID,EI.TaxPayerID,EI.LastName,EI.FirstName,EI.WorkLocationJurisdictionCode,T.EventID, PeriodTypeCode, REF, T.OpenLeaveIndicatorCode,GroupNumber 
			,case when T.PeriodTypeCode = 'INT' then FIRST_DAY_OF_LEAVE else null end, T.WORK_RELATED_INDICATOR

Order by	EI.EmployeeID,T.EventID, CONVERT(VARCHAR(10), Min(cast(T.FIRST_DAY_OF_LEAVE as Date)), 112)

---------------------------------------------------------------------------------------------
Drop Table #T1
Drop Table #T2
Drop Table #T3
Drop table #Tmp_Bereavement

--Set @varLogMsg = @varLogMsg + ' - Record Count: ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
---------------------------------------------------------------------------------------------




/******************************************************************  
	Header Record Mapping  
*******************************************************************/  
Set @varLogMsg = 'Header Record Mapping'   

Select @key = 'H'

Insert Into DataIOGenericFMLA (
	mapJobID,
	mapJobRunLogID,
	mapDirectionFlag,
	mapSystemID,
	mapClientID,
	mapRecordType,
	mapActionCode,
	mapErrorCode,
	KeyField1,
	KeyField2,
	KeyField3,
	Field1,
	Field2,
	Field3,
	Field4,
	Field5,
	Field6,
	Field7)
Select Distinct
	@intJobID,														-- mapJobID  
	@intJobRunLogID,												-- mapJobRunLogID  
	0,																-- mapDirectionFlag 
	@intSystemID,													-- mapSystemID  
	@intClientID,													-- mapClientID  
	'HD',															-- mapRecordType  
	NULL,															-- mapActionCode  
	NULL,															-- mapErrorCode 
	@key,															-- KeyField1  
	@key,															-- KeyField2  
	@key,															-- KeyField3


	'Employee Number',												-- Field1  
	'Employee First Name',											-- Field2 
	'Employee Last Name',											-- Field3 
	'Effective Date',												-- Field4 
	'File Action',													-- Field5 
	'File Action Reason',											-- Field6 
	'UNUM Leave Number'												-- Field7 


Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/***************************************************
Get Main Output (NON-LTD)
***************************************************/
Set @varLogMsg = 'Get Main Output (NON-LTD)'  

/************************************/
Select Distinct  KeyField1, KeyField2,  cast(Min(PeriodID) as varChar) + '-' + Status as KeyField3 , ActionDate
Into #Tmp_Reduced  
From (
Select distinct 
Ta.KeyField1,
Ta.KeyField2,
Ta.PeriodID,
Ta.Status,
Max(cast(Tb.ESTIMATED_LAST_DATE_OF_LEAVE as Date)) as ActionDate
FROM #T4 Ta
Left Join #T4 Tb
	On Ta.KeyField1 = Tb.KeyField1
	and Ta.REF = Tb.REF
	and Tb.ESTIMATED_LAST_DATE_OF_LEAVE < Ta.FIRST_DAY_OF_LEAVE
	and Tb.PeriodTypeCode = 'C'
Where Ta.PeriodTypeCode = 'R'
and Ta.KeyField2 <> 'R-FTV_STD'
Group by Ta.KeyField1, Ta.KeyField2, Ta.PeriodID, Ta.Status
) T
Where ActionDate is not null
Group by  KeyField1, KeyField2, Status, ActionDate
/************************************/ 
                                
INSERT INTO DataIOGenericFMLA (                           
 mapJobID,                                                                                                
 mapJobRunLogID,                                                                                                
 mapDirectionFlag,                                                                                                
 mapSystemID,                                  
 mapClientID,               
 mapRecordType,                     
 mapActionCode,                                                                                                
 mapErrorCode,                                       
 KeyField1,                                                                                                
 KeyField2,         
 KeyField3,                                                                        

 Field1,                        -- 'Employee Number'	(Field1)                      
 Field2,          -- 'Employee First Name'(Field2)        
 Field3,                        -- 'Employee Last Name' (Field3)     
 Field4,                        -- 'Effective Date'		(Field4)            
 Field5,						-- 'File Action'		(Field5)                                                         
 Field6,                        -- 'File Action Reason' (Field6)    
 Field7,                        -- 'UNUM Leave Number'  (Field7)                                

 Field12,                        -- 'CONFIRMED_RTW_DATE'  (Field7)  

 Field38,						-- Track Begin Date
 Field39,						-- Track End

 Field61,						-- Track RSN_ShortDescription   
 Field16
 )

 Select Distinct
	@intJobID,														-- mapJobID           
	@intJobRunLogID,												-- mapJobRunLogID 
	0,																-- mapDirectionFlag   
	@intSystemID,													-- mapSystemID                     
	@intClientID,													-- mapClientID                    
	'D',															-- mapRecordType        
	NULL,															-- mapActionCode                          
	NULL,															-- mapErrorCode   

	T.KeyField1														as Keyfield1,
	T.KeyField2														as Keyfield2,													
	case 
		when T.PeriodTypeCode = 'R' then 
		Replace(T.KeyField3,'Open','Closed') 
		else T.KeyField3 end										as Keyfield3,     

	Cast(T.EmployeeID as int),
	T.FirstName,
	T.LastName,

	Format(
	Case 
		when PeriodTypeCode = 'C' and  Status = 'Open' then FIRST_DAY_OF_LEAVE
		when PeriodTypeCode = 'C' and  Status = 'Closed' then isnull(CONFIRMED_RTW_DATE,dateadd(day,1,ESTIMATED_LAST_DATE_OF_LEAVE))
		when PeriodTypeCode = 'R' then dateadd(day,1,TR.ActionDate)
		else Null end 
	 ,'yyyyMMdd')
	as EffectiveDate,

	Case 
--		When T.PeriodTypeCode = 'R' then 'FTV_LOARETURN' 
		When T.PeriodTypeCode = 'R' then 'LOA_RETURN' 
		When Status = 'Closed' and CONFIRMED_RTW_DATE is null then 'FTV_LOAEND' 
--		When Status = 'Closed' and CONFIRMED_RTW_DATE is null then 'FTV_LOA' 
--		When Status = 'Closed'and CONFIRMED_RTW_DATE is not null then 'FTV_LOARETURN' 
		When Status = 'Closed'and CONFIRMED_RTW_DATE is not null then 'LOA_RETURN' 
		When Status = 'Open'  then 'FTV_LOA' 
	else Null end as FileAction,

	Case 
		When T.PeriodTypeCode = 'R' then 'FTV_LOARETURN' 
		When Status = 'Closed'and CONFIRMED_RTW_DATE is not null then 'FTV_LOARETURN' 
	else T.REF end,
--	T.REF,
	T.EventID

	/* Tracking */

	,CONFIRMED_RTW_DATE

	, FIRST_DAY_OF_LEAVE as BeginDate	
	, cast(isnull(CONFIRMED_RTW_DATE,dateadd(day,1,ESTIMATED_LAST_DATE_OF_LEAVE)) as Date) as EndDate 
	,T.RSN_ShortDescription
	,T.REF
FROM #T4 T
	Left Join #Tmp_Reduced TR
	On	T.KeyField1 = TR.KeyField1
	and T.KeyField2 = TR.KeyField2
	and T.KeyField3 = TR.KeyField3
	 
Where 
	T.PeriodTypeCode = 'C' or (T.PeriodTypeCode = 'R' and TR.KeyField1 is not null) 

--Where LTD_ClaimId is null

--Group by 	EI.EmployeeID,EI.LastName,EI.FirstName,EI.WorkLocationJurisdictionCode,T.EventID, PeriodTypeCode, REF, OpenLeaveIndicatorCode, GroupNumber
--Order by	EmployeeID,EventID, CONVERT(VARCHAR(10), cast(FIRST_DAY_OF_LEAVE as Date), 112)

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

Drop table #Tmp_Reduced

/*************************************************************************                                      
#001. Create Closed Records for Open(with a Confirmed Return to Work Date).                        
Notes:                                                                                    
*************************************************************************/ 
Set  @varLogMsg = 'Create Closed Records for Open(with a Confirmed Return to Work Date)' 

INSERT INTO DataIOGenericFMLA (                        
 mapJobID,         
 mapJobRunLogID,                                         
 mapDirectionFlag,                                  
 mapSystemID,                 
 mapClientID,                               
 mapRecordType,         
 mapActionCode,                                
 mapErrorCode,                                       
 KeyField1,                            
 KeyField2,                  
 KeyField3,    
                                          
 Field1,                        -- 'Employee Number'	(Field1)                      
 Field2,                        -- 'Employee First Name'(Field2)                                                            
 Field3,                        -- 'Employee Last Name' (Field3)     
 Field4,                        -- 'Effective Date'		(Field4)            
 Field5,						-- 'File Action'		(Field5)                                                         
 Field6,                        -- 'File Action Reason' (Field6)    
 Field7,                        -- 'UNUM Leave Number'  (Field7)                                                                         

 Field12,						-- Track RTW Date

 Field38,						-- Track Begin Date
 Field39,						-- Track End

 Field40,
 Field50,
 Field61	
 )
 SELECT DISTINCT
	 D1.mapJobID,         
	 D1.mapJobRunLogID,                                         
	 D1.mapDirectionFlag,                                  
	 D1.mapSystemID,                                                                                        
	 D1.mapClientID,                                                                                               
	 D1.mapRecordType,         
	 Case When isnull(D2.KeyField3,'') = ''  then 'N' Else 'C' END,        
	 D1.mapErrorCode,        
	 D1.KeyField1,                                                               
	 D1.KeyField2,    
	 
	 Replace(D1.KeyField3,'Open','Closed') as KeyField3,
	 
	 
	D1.Field1,                        -- 'Employee Number'		(Field1)                      
	D1.Field2,                        -- 'Employee First Name'	(Field2)                                                            
	D1.Field3,                        -- 'Employee Last Name'	(Field3)     
	   
	Format(
	 cast(D1.Field12 as Date)
	 ,'yyyyMMdd'),					-- 'Effective Date'		(Field4) 
	         
--	'FTV_LOARETURN',			   -- 'File Action'			(Field5)                                                         
	'LOA_RETURN',				   -- 'File Action'			(Field5)                                                         
	

--	D1.Field6,                        -- 'File Action Reason'	(Field6)    
	'FTV_LOARETURN',                  -- 'File Action Reason'	(Field6)    
	D1.Field7,                        -- 'UNUM Leave Number'	(Field7) 
     
	D1.Field12,                                            
	D1.Field38, 
	D1.Field39, 
 
	 '001',
	 'Create Closed Records for Open(with a Confirmed Return to Work Date)'
	  , D1.Field61	
From DataIOGenericFMLA D1 
	
	Left JOIN ArchiveDataIOGenericFMLA D2
		On D1.mapJobID = D2.mapJobID
		And D1.KeyField1 = D2.KeyField1
		AND D1.KeyField2 = D2.KeyField2
		and D2.KeyField3 Like '%Closed%'
		 
   Where D1.mapJobID = @intJobID    
    And D1.mapRecordType = 'D'          
	And D1.mapDirectionFlag = 0                                                                                      
	And D1.mapErrorCode Is Null                                                            
	and D1.KeyField3 Like '%Open%'
	and D1.KeyField2 Not Like 'R-%'  
	and isnull(D1.Field12,'') <> ''  

Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)                                   
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/*************************************************************************                                      
#002. Create Open Records for all Closed --  (with a Confirmed Return to Work Date)
Notes: Used for reporting corrections                                                                                    
*************************************************************************/ 
Set @varLogMsg = 'Create Open Records for Closed(with no Open)' 

INSERT INTO DataIOGenericFMLA (                        
 mapJobID,         
 mapJobRunLogID,                                         
 mapDirectionFlag,                                  
 mapSystemID,                                                                                        
 mapClientID,                                                                         
 mapRecordType,         
 mapActionCode,                                
 mapErrorCode,                                       
 KeyField1,                                                                        
 KeyField2,                  
 KeyField3,                                             

 Field1,                        -- 'Employee Number'	(Field1)                      
 Field2,                -- 'Employee First Name'(Field2)                                                            
 Field3,                        -- 'Employee Last Name' (Field3)  
    
 Field4,                        -- 'Effective Date'		(Field4)            
 Field5,						-- 'File Action'		(Field5)                                                         
 Field6,                        -- 'File Action Reason' (Field6)    
 Field7,                        -- 'UNUM Leave Number'  (Field7)                                                                         

 Field12,						-- Track RTW

 Field38,						-- Track Begin Date
 Field39,						-- Track End

 Field40,
 Field50,
 Field61
 )
 SELECT DISTINCT
	 D1.mapJobID,         
	 D1.mapJobRunLogID,                                         
	 D1.mapDirectionFlag,                                  
	 D1.mapSystemID,                                                                                        
	 D1.mapClientID,                                                                                               
	 D1.mapRecordType,         
	 D1.mapActionCode,                                
	 D1.mapErrorCode,                                       
	 D1.KeyField1,                                              
	 D1.KeyField2,    
	 
	 Replace(D1.KeyField3,'Closed','Open') as KeyField3,
	                                                            
	 Field1,                        -- 'Employee Number'		(Field1)                      
	 Field2,                        -- 'Employee First Name'	(Field2)                                                            
	 Field3,                        -- 'Employee Last Name'	(Field3)     
	
	 Format(
	 cast(Field38 as Date)
	 ,'yyyyMMdd'),					-- 'Effective Date'		(Field4)            

	 'FTV_LOA',						-- 'File Action'			(Field5)                                                         
	
	 Field16,                        -- 'File Action Reason'	(Field6)    
	 Field7,                        -- 'UNUM Leave Number'	(Field7) 
        
     Field12,                                        
	 Field38, 
	 Field39, 
	 
	 '002',
	 'Create Open Records for all Closed (with a Confirmed Return to Work Date)'
	 ,D1.Field61
From DataIOGenericFMLA D1 
			 
   Where D1.mapJobID = @intJobID    
   And D1.mapRecordType = 'D'                                             
	And D1.mapDirectionFlag = 0                                                                                      
	And D1.mapErrorCode Is Null    
	and D1.KeyField2 Not Like 'R-%'                 
	and D1.KeyField3 Like '%Closed%'
	-- and isnull(D1.Field12,'') <> '' 
	and isNull(D1.Field40,'') Not in ('001')

Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)                                   
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/*************************************************************************         
#003. Create Open Records for Closed(with no Confirmed Return to Work Date).                        
Notes:         
*************************************************************************/ 
Set  @varLogMsg = 'Create Open Records for Closed(with no Confirmed Return to Work Date)' 

Select KeyField1, KeyField2, KeyField3, mapActionCode, CONVERT(VARCHAR(10), Cast(Field38 AS DATE), 112) as BeginDate, CONVERT(VARCHAR(10), Cast(Field39 AS DATE), 112) as EndDate, Field12,
	ROW_NUMBER() OVER(PARTITION BY KeyField1 ORDER BY  CONVERT(VARCHAR(10), Cast(Field38 AS DATE), 112) Desc) AS RowNumber
into #TempLastReported
From DataIOGenericFMLA 
Where mapJobID = @intJobID    
    And mapRecordType = 'D'                                             
	And mapDirectionFlag = 0 
	And mapErrorCode Is Null                                                            
	and isNull(Field40,'') Not in ('001','002')


--INSERT INTO DataIOGenericFMLA (                        
-- mapJobID,         
-- mapJobRunLogID,                                         
-- mapDirectionFlag,                                  
-- mapSystemID,                                                                                        
-- mapClientID,                                                                                               
-- mapRecordType,         
-- mapActionCode,                                
-- mapErrorCode,                                       
-- KeyField1,                                                                                                
-- KeyField2,                  
-- KeyField3,                                             
-- Field1,                        -- ADD/CORRECT  (Field1)   
-- Field2,						-- EMPLOYEE ID   (Field2)             
-- Field3,                        -- EMPLOYEE LAST (Field3)     
-- Field4,						-- EMPLOYEE FIRST   (Field4)
-- Field5,                        -- WORK STATE    (Field5)                                         
-- Field6,                        -- LEAVE_ID     (Field6)                                                                                                
-- Field7,                        -- LEAVE_TYPE   (Field7)                                                                    
-- Field8,						-- LEAVE OF ABSENCE TYPE  (Field8)    
-- Field9,						-- FIRST DAY OF LEAVE   (Field9)                                                                                  
-- Field10,                       -- LESTIMATED LAST DATE OF LEAVE (Field10)                
-- Field11,						-- LAST DAY WORKED   (Field11)  
-- Field12,						-- CONFIRMED RTW DATE    (Field12)    
-- Field13,                       -- STATUS     (Field13)            
-- Field14,                       -- REDUCED HOURS   (Field14) 
-- Field15,            -- WORK RELATED INDICATOR   (Field15)   
-- Field40,
-- Field50,
-- Field61
-- )

--SELECT DISTINCT
--	 D1.mapJobID,         
--	 D1.mapJobRunLogID,                                         
--	 D1.mapDirectionFlag,                                  
--	 D1.mapSystemID,                                   
--	 D1.mapClientID,                
--	 D1.mapRecordType,         
--	 D1.mapActionCode,                               
--	 D1.mapErrorCode,                                       
--	 D1.KeyField1,                                                                                                
--	 'USA-Administrative Leave',                     
	 
--	 Replace(D1.KeyField3,'Closed','Open') as KeyField3,
	                                              
--	 D1.Field1,		                -- ADD/CORRECT				(Field1)   
--	 D1.Field2,						-- EMPLOYEE ID				(Field2)             
--	 D1.Field3,                     -- EMPLOYEE LAST			(Field3)     
--	 D1.Field4,						-- EMPLOYEE FIRST			(Field4)
--	 D1.Field5,                     -- WORK STATE				(Field5)                                         
--	 D1.Field6,                     -- LEAVE_ID					(Field6)                                               
--	 D1.Field7,						-- LEAVE_TYPE				(Field7)                                      
--	 'USA-Administrative Leave',	-- LEAVE OF ABSENCE TYPE	(Field8)    
                                     
--	 Convert(VarChar(10),Cast(Dateadd(dd,1,D1.Field10) AS DATETIME),101) as Field9 ,                     -- FIRST DAY OF LEAVE		(Field9) 
--	 Convert(VarChar(10),Cast(Dateadd(dd,1,D1.Field10) AS DATETIME),101) as Field10,                    -- LESTIMATED LAST DATE OF LEAVE (Field10)      
--	 D1.Field11,					-- LAST DAY WORKED			(Field11)  
--	 D1.Field12,					-- CONFIRMED RTW DATE		(Field12)    
--	 'Closed',                      -- STATUS					(Field13)            
--	 D1.Field14,                    -- REDUCED HOURS			(Field14) 
--	 D1.Field15,                     -- WORK RELATED INDICATOR   (Field15)   
--	 '003',
--	 'Create Open Records for Closed(with no Confirmed Return to Work Date)'
--	 ,D1.Field61
--From DataIOGenericFMLA D1 
	
--	JOIN #TempLastReported T On 
--		T.KeyField1	= D1.KeyField1 and 
--		T.KeyField2	= D1.KeyField2 and 
--		T.KeyField3 = D1.KeyField3 and 
--		T.RowNumber = 1 
--		and T.KeyField3 Like '%Closed%'
--		and isnull(T.Field12,'') = ''  

--	Left JOIN ArchiveDataIOGenericFMLA D2
--		On D1.mapJobID = D2.mapJobID
--		And D1.KeyField1 = D2.KeyField1
--		And D1.KeyField2 = D2.KeyField2
--		And D2.KeyField3 Like '%Closed%'
		 
--	Left Join #STD_MAXED STD
--		On STD.mapJobID = D1.mapJobID 
--		And STD.EventId = D1.KeyField1
		 
--	Left Join #LTD_Pending LTD
--		On STD.mapJobID = LTD.mapJobID
--		And STD.SubscriberID = LTD.SubscriberID 

--   Where D1.mapJobID = @intJobID    
--    And D1.mapRecordType = 'D'                                             
--	And D1.mapDirectionFlag = 0                                                                                      
--	And D1.mapErrorCode Is Null                                                            
--	And D1.KeyField3 Like '%Closed%'
--	And isnull(D1.Field12,'') = ''  
--	And isNull(D1.Field40,'') Not in ('001','002')
--	and (STD.EventId is Null and LTD.SubscriberID is Null)
--	and D1.Field61 not Like 'Pregnancy%Related'
--	--and D1.Field61 not Like 'Newborn%Mother'
		       
--Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)                      
--Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/***************************************************
Get Main Output (LTD)
Notes 
o	If an STD claim exhausts and moves to LTD and the LTD is approved, do not sent an FTV_LOAEND row, 
send an FTV_LTD row with the begin date of EP or Override EP +1 as the begin date for the LTD.  
There will be no further rows after the LTD approval has been sent.
***************************************************/
Set @varLogMsg = 'Get Main Output (LTD)'  

INSERT INTO DataIOGenericFMLA (                           
 mapJobID,                                                               
 mapJobRunLogID,                                                                                                
 mapDirectionFlag,                   
 mapSystemID,                                
 mapClientID,        
 mapRecordType,                     
 mapActionCode,                                                                                                
 mapErrorCode,                                       
 KeyField1,                                          
 KeyField2,         
 KeyField3,                                                                      

 Field1,                        -- 'Employee Number'	(Field1)                      
 Field2,                        -- 'Employee First Name'(Field2)                                                            
 Field3,                        -- 'Employee Last Name' (Field3) 
 Field4,                        -- 'Effective Date'		(Field4)            
 Field5,						-- 'File Action'		(Field5)         
 Field6,             -- 'File Action Reason' (Field6)    
 Field7                        -- 'UNUM Leave Number'  (Field7)                                                                         

 --Field38,						-- Track Begin Date
 --Field39,						-- Track End
   
 )

 Select Distinct
	@intJobID,														-- mapJobID           
	@intJobRunLogID,												-- mapJobRunLogID 
	0,																-- mapDirectionFlag                 
	@intSystemID,													-- mapSystemID                     
	@intClientID,													-- mapClientID                    
	'D',															-- mapRecordType        
	NULL,															-- mapActionCode                          
	NULL,															-- mapErrorCode   

	T.KeyField1														as Keyfield1,
	'FTV_LTD'														as KeyField2,
	'1-Open'														as KeyField3,


	Cast(T.EmployeeID as int),
	T.FirstName,
	T.LastName,
	
	Format(LTD.EliminationPeriodEndDate,'yyyyMMdd')	as EffectiveDate,

	'FTV_LOA' as FileAction,
	'FTV_LTD' as FileActionReason,
	T.LTD_ClaimId

From #T4 T

	JOIN #TempLastReported T2 On 
		T.KeyField1	= T2.KeyField1 and 
		T.KeyField2	= T2.KeyField2 and 
		T.KeyField3 = T2.KeyField3 and 
		T2.RowNumber = 1 
		and T2.KeyField2 Like '%FTV_STD%'
		and T2.KeyField3 Like '%Closed%'
		and T.LTD_ClaimId is not null 

	Left Join #TmpLTDClaims LTD
	On LTD.EventID = T.EventID
	and  LTD.ClaimId = T.LTD_ClaimId 

Join #EmployeeInfo EI
	ON EI.EventID = T.EventID 
	and EI.RowNumber = 1



Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


--/*************************************************************************         
--#004.                 
--Notes:  
--o	If an STD claim exhausts and there is an LTD claim but it is pending 
--	and the leave closes then send an FTV_LOAEND row with the effective date 
--	as the end date of the last approved leave period + 1 day.  
--	If the LTD claim is approved at a later date then send the FTV_LTD row 
--	at that time with the begin date of EP or Override EP + 1                                          
--*************************************************************************/ 
--Set  @varLogMsg = 'Create Open Records for Closed(with no Confirmed Return to Work Date)' 

--INSERT INTO DataIOGenericFMLA (                        
-- mapJobID,         
-- mapJobRunLogID,                                         
-- mapDirectionFlag,                                  
-- mapSystemID,                                                                                        
-- mapClientID,                                        
-- mapRecordType, 
-- mapActionCode,                                
-- mapErrorCode,                                       
-- KeyField1,            
-- KeyField2,                  
-- KeyField3,                                             

-- Field1,                        -- 'Employee Number'	(Field1)                      
-- Field2,                        -- 'Employee First Name'(Field2)                                                            
-- Field3,                        -- 'Employee Last Name' (Field3)     
-- Field4,                        -- 'Effective Date'		(Field4)            
-- Field5,						-- 'File Action'		(Field5)                                                         
-- Field6,                        -- 'File Action Reason' (Field6)    
-- Field7,                        -- 'UNUM Leave Number'  (Field7)  
 
-- Field40,
-- Field50
-- )

--SELECT DISTINCT
--	 D1.mapJobID,         
--	 D1.mapJobRunLogID,                                         
--	 D1.mapDirectionFlag,     
--	 D1.mapSystemID,        
--	 D1.mapClientID,                                
--	 D1.mapRecordType,         
--	 D1.mapActionCode,                                 
--	 D1.mapErrorCode, 
	 
--	T.KeyField1														as Keyfield1,
--	T.KeyField2														as KeyField2,
--	T.KeyField3														as KeyField3,


--	T.EmployeeID,
--	T.FirstName,
--	T.LastName,
	
--	Format(Dateadd(day,1, cast(T.ESTIMATED_LAST_DATE_OF_LEAVE  as Date)),'yyyyMMdd')	as EffectiveDate,

--	'FTV_STD' as FileAction,
--	'FTV_LOAEND' as FileActionReason,
--	T.Field7,
	                                      
	
--	 '004',
--	 'Create Closed Records for STD with no LTD - FTV_LOAEND'

--From DataIOGenericFMLA D1 
	
--	JOIN #TempLastReported T On 
--		T.KeyField1	= D1.KeyField1 and 
--		T.KeyField2	= D1.KeyField2 and 
--		T.KeyField3 = D1.KeyField3 and 
--		T.RowNumber = 1 
--		and T.KeyField3 Like '%Closed%'

--	Left JOIN ArchiveDataIOGenericFMLA D2
--		On D1.mapJobID = D2.mapJobID
--		And D1.KeyField1 = D2.KeyField1
--		And D1.KeyField2 = D2.KeyField2
--		And D2.KeyField3 Like '%Closed%'
		 
--	Left Join #STD_MAXED STD
--		On STD.mapJobID = D1.mapJobID 
--		And STD.EventId = D1.KeyField1
		 
--	Left Join #LTD_Pending LTD
--		On STD.mapJobID = LTD.mapJobID
--		And STD.SubscriberID = LTD.SubscriberID 

--   Where D1.mapJobID = @intJobID    
--    And D1.mapRecordType = 'D'                                             
--	And D1.mapDirectionFlag = 0                                     
--	And D1.mapErrorCode Is Null                                                            
--	And D1.KeyField3 Like '%Closed%'
--	And isnull(D1.Field12,'') = ''  
--	And isNull(D1.Field40,'') Not in ('001','002')
--	and STD.EventId is not Null 
--	and LTD.SubscriberID is not Null

--Drop Table #TempLastReported

--/*************************************************************************         
--#005. Create Open Records for USA-Administrative Leave.                        
--Notes:  
--	  If the leave was pending in Navilink and then is Denied and closed without any leave period being approved, 
--	  we need to track the pending internally for this tracking as 
--	  we then need to send an ADD (A) row for Leave of Absence type of USA-Administrative leave 
--	  with the leave begin date and end date would be equal to the begin date of the earliest denied period for the closed leave event.                                     
--*************************************************************************/ 
--Set  @varLogMsg = 'Create Open Records for USA-Administrative Leave(Denied and closed without being approved)' 

--Select Ev.EventID, Lv.CurrentStatus
--into #LV_APPROVED
--	FROM DataIOFMLEvent Ev    

--	JOIN DataIOFMLLeave Lv           
--	ON Lv.mapJobID = Ev.mapJobID                                                                   
--	AND Lv.EventID = Ev.EventID  
 
--where 
--	Ev.MapJobID = @intJobID 
--	and Lv.CurrentStatus = 'APPROVED'
--	and Lv.PeriodTypeCode <> 'INT'

--INSERT INTO DataIOGenericFMLA (                        
-- mapJobID,         
-- mapJobRunLogID,                                         
-- mapDirectionFlag,                                  
-- mapSystemID,                                                                                        
-- mapClientID,                                                                                               
-- mapRecordType,         
-- mapActionCode,                                
-- mapErrorCode,                                       
-- KeyField1,                                                                               
-- KeyField2,                  
-- KeyField3,                                             
-- Field1,                 -- ADD/CORRECT  (Field1)   
-- Field2,						-- EMPLOYEE ID   (Field2)   
-- Field3,                        -- EMPLOYEE LAST (Field3)     
-- Field4,						-- EMPLOYEE FIRST   (Field4)
-- Field5,     -- WORK STATE    (Field5)  
-- Field6,                   -- LEAVE_ID     (Field6)                    
-- Field7,                        -- LEAVE_TYPE   (Field7)                                                                   
-- Field8,						-- LEAVE OF ABSENCE TYPE  (Field8)    
-- Field9,						-- FIRST DAY OF LEAVE   (Field9)                                                                                  
-- Field10,                       -- LESTIMATED LAST DATE OF LEAVE (Field10)                
-- Field11,						-- LAST DAY WORKED   (Field11)  
-- Field12,						-- CONFIRMED RTW DATE    (Field12)    
-- Field13,                  -- STATUS     (Field13)            
-- Field14,                       -- REDUCED HOURS   (Field14) 
-- Field15,                       -- WORK RELATED INDICATOR   (Field15)   
-- Field40,
-- Field50
-- )

-- Select  
	
--	@intJobID,														-- mapJobID           
--	@intJobRunLogID,												-- mapJobRunLogID 
--	0,																-- mapDirectionFlag                  
--	@intSystemID,													-- mapSystemID                     
--	@intClientID,													-- mapClientID                    
--	'D',															-- mapRecordType      
--	NULL,															-- mapActionCode                       
--	NULL,															-- mapErrorCode  

--	Ev.EventID																	as KeyField1 
--	,'USA-Administrative Leave'													as KeyField2
--	,Cast(Min(Lv.PeriodID) as Varchar) + '-' + EV.OpenLeaveIndicatorCode		as KeyField3
	
--	,Null																		-- ADD/CORRECT  (Field1)  
--	,Rtrim(isnull(EI.EmployeeID,'')) as EmployeeID								-- EMPLOYEE ID   (Field2) 
--	,EI.LastName																-- EMPLOYEE LAST (Field3)  
--	,EI.FirstName																-- EMPLOYEE FIRST   (Field4)   
--	,EI.WorkLocationJurisdictionCode											-- WORK_STATE    (Field5)   

--	,Ev.EventID																	-- LEAVE_ID     (Field6)

--	,Case 
--		when Lv.PeriodTypeCode = 'FULL'	Then 'C'
--		when Lv.PeriodTypeCode = 'INT'	Then 'I'    
--		when Lv.PeriodTypeCode = 'RED'	Then 'R' 
--	Else Lv.PeriodTypeCode End as PeriodTypeCode								-- LEAVE_TYPE   (Field7) 

--	,'USA-Administrative Leave'													-- LEAVE OF ABSENCE TYPE  (Field8) 

--	,Convert(VarChar(10),Min(Cast(LV.BeginDate AS DATETIME)),101)		AS FIRST_DAY_OF_LEAVE	
--	,Convert(VarChar(10),Min(Cast(LV.BeginDate AS DATETIME)),101)		AS ESTIMATED_LAST_DATE_OF_LEAVE	
--	,Convert(VarChar(10),Min(Cast(EV.LastWorkDate AS DATETIME)),101)	AS LAST_DAY_WORKED
--	 ,CASE 
--		WHEN EV.RTWDateTypeCode = 'C'
--		THEN Convert(VarChar(10),Min(Cast(EV.RTWDate AS DATETIME)),101)	                                                                 
--		END															AS CONFIRMED_RTW_DATE
--	,Case 
--		When EV.OpenLeaveIndicatorCode = 'O' then 'Open'
--		When EV.OpenLeaveIndicatorCode = 'C' then 'Closed'
--		Else EV.OpenLeaveIndicatorCode End as OpenLeaveIndicatorCode
	
--	,Null
--	,'N'

--	,'005'
--	,'Denied and closed without being approved'

--	FROM DataIOFMLEvent Ev    

--	JOIN DataIOFMLLeave Lv           
--	ON Lv.mapJobID = Ev.mapJobID                                                                   
--	AND Lv.EventID = Ev.EventID  
 
--	Left Join DataIOFMLRefReasonForLeave RSN
--	On	RSN.ID = Ev.ReasonForLeaveID
--	And	RSN.mapJobID = Ev.mapJobId

--	Join #EmployeeInfo EI
--	ON EI.EventID = Ev.EventID 

--where 
--	Ev.MapJobID = @intJobID 
--    and Lv.CurrentStatus = 'DENIED' 
--	and Lv.PeriodTypeCode = 'FULL'	
--	and EV.OpenLeaveIndicatorCode = 'C'
--	AND RSN.ShortDescription <> 'ADA'
--	-- AND EV.LastWorkDate is not null 
--	and Ev.EventID Not in (Select EventID From #LV_APPROVED)
----	and  Ev.EventID >= '15303223'
---- Lv.CurrentStatus
 
----OpenLeaveIndicatorCode
----Closed
--Group by Ev.EventID, EV.OpenLeaveIndicatorCode

--	,EI.EmployeeID
--	,EI.TaxPayerID
--	,EI.LastName
--	,EI.FirstName
--	,EI.WorkLocationJurisdictionCode
--	,Lv.PeriodTypeCode 
--	,EV.RTWDateTypeCode

--Order by Min(Cast(LV.BeginDate AS DATETIME)) DESC

--Drop taBLE #LV_APPROVED

--/********************************************************************************************************
--Rule: #006
--     If we have sent a row on the file and then the leave event (all periods) is cancelled, 
--     send an A row on the file with a confirmed RTW date equal to the earliest begin date of the leave that had been sent
--*********************************************************************************************************/

--Set @varLogMsg = 'Identify Cancelled Leaves' 

--/**************************
--Identify Cancelled Leaves
--***************************/
--/* Checking against the archive */
--Select Distinct KeyField1,	KeyField2,	KeyField3,	Field1,	Field2,	Field3,	Field4,	Field5,	Field6,	Field7,	
--		Field8, Field9,	Field10,	Field11,	Field12,	Field13,	Field14,	Field15, Field61, Null as MapErrorCode
--Into #Tmp_Cancelled
--from ArchiveDataIOGenericFMLAHistory A
--where A.MapJobID = @intJobID
--and A.Keyfield1 in (
--                /* Identify Cancelled */
--                Select Cast(Ev.EventID as Varchar)
--                From DataIOFMLEvent Ev
--                Left Join DataIOFMLLEave Lv
--                                On          Lv.mapJobId = Ev.mapJobId
--                                And        Lv.EventId = Ev.EventId
--                                And Lv.CurrentStatus Not Like 'Cancelled%' 
--                Where Ev.mapjobid = @intJobID
--                And Lv.EventId Is Null 
--)
--and        A.mapActionCode is not Null
--and        A.mapErrorCode is Null
--and (A.Field31+A.Field32+A.Field33+A.Field34)>0
--and isNull(A.Field50,'') <> 'Cancelled without being closed' 

--/**************************
--Remove Administrative Leaves
--***************************/
--Select KeyField1, Max(Cast(Field9 as Date)) as Field9 
--Into #AdminLeaveSent 
--From #Tmp_Cancelled
--Where Field8 = 'USA-Administrative Leave'
--Group by KeyField1

--Update  C
--Set MapErrorCode = 99 
--from #Tmp_Cancelled C
--Join #AdminLeaveSent AL
--On C.KeyField1 = AL.KeyField1
--and Cast(C.Field9 as Date) <=  Cast(AL.Field9 as Date)

--/**************************
--Remove Closed Leaves
--***************************/
--Select KeyField1, Max(Cast(Field9 as Date)) as Field9
--Into #CloseLeaveSent 
--From #Tmp_Cancelled
--Where Field13 = 'Closed'
--and MapErrorCode is null
--Group by KeyField1

--Update  C
--Set MapErrorCode = 98 
--from #Tmp_Cancelled C
--Join #CloseLeaveSent AL
--On C.KeyField1 = AL.KeyField1
--and Cast(C.Field9 as Date) <= Cast(AL.Field9 as Date)

--/**************************
--Get Results 
--***************************/
--INSERT INTO DataIOGenericFMLA (                        
-- mapJobID,         
-- mapJobRunLogID,            
-- mapDirectionFlag,                                  
-- mapSystemID,                                                                               
-- mapClientID,                                                                                               
-- mapRecordType,         
-- mapActionCode,                                
-- mapErrorCode,                                       
-- KeyField1,                                                                               
-- KeyField2,                  
-- KeyField3,                                             
-- Field1,                 -- ADD/CORRECT  (Field1)   
-- Field2,						-- EMPLOYEE ID   (Field2)   
-- Field3,                        -- EMPLOYEE LAST (Field3)     
-- Field4,						-- EMPLOYEE FIRST   (Field4)
-- Field5,                        -- WORK STATE    (Field5)                                         
-- Field6,                   -- LEAVE_ID     (Field6)                        
-- Field7,                        -- LEAVE_TYPE   (Field7)                                        
-- Field8,						-- LEAVE OF ABSENCE TYPE  (Field8)    
-- Field9,						-- FIRST DAY OF LEAVE   (Field9)                                                                                  
-- Field10,                       -- LESTIMATED LAST DATE OF LEAVE (Field10)             
-- Field11,						-- LAST DAY WORKED   (Field11)  
-- Field12,						-- CONFIRMED RTW DATE    (Field12)    
-- Field13,                       -- STATUS     (Field13)            
-- Field14,                       -- REDUCED HOURS   (Field14) 
-- Field15,                       -- WORK RELATED INDICATOR   (Field15)   
-- Field40,
-- Field50
-- )

--Select 
--	@intJobID,														-- mapJobID           
--	@intJobRunLogID,												-- mapJobRunLogID 
--	0,																-- mapDirectionFlag   
--	@intSystemID,													-- mapSystemID                     
--	@intClientID,													-- mapClientID                    
--	'D',															-- mapRecordType        
--	NULL,															-- mapActionCode                          
--	NULL,															-- mapErrorCode  

--	KeyField1, KeyField2, Replace(KeyField3,'Open','Closed'), Field1, Field2, Field3,	Field4,	Field5,	
--	Field6, Field7,	Field8, Field9,	Field10,	Field11,	Field9,	'Closed',	Field14,	Field15, '006'
--	,'Cancelled without being closed' 

--From #Tmp_Cancelled
--Where MapErrorCode is null

--Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)                          
--Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

--Drop table #Tmp_Cancelled
--Drop table #AdminLeaveSent
--Drop table #CloseLeaveSent

/**************************************************************************/


/*************************************************************************                        
11.For a delivering mom leave that moves from Pregnancy to Newborn mother, do not send a closed row for the pregnancy leave: internal to UNUM note.  
When the leave moves from Pregnancy to Newborn mother it is likely that the Leave Absence type would change for Workday, 
so we would send an ADD (A) row for the new Leave Absence type                                                                               
*************************************************************************/  
Set  @varLogMsg = 'Error out Pregnancy Related with no RTW'  

Update D                   
	Set mapErrorCode = '91',                                                                                      
    Field40 = 91,
    Field42 = 91,
    Field50 = @varLogMsg    
From DataIOGenericFMLA D  
Where D.mapJobID = @intJobID 
	And D.mapRecordType = 'D'                                             
	And D.mapDirectionFlag = 0                                                                                      
	And D.mapErrorCode Is Null   
	
	And isnull(D.Field12,'') = '' 
	And D.KeyField3 Like '%Closed%'
	and D.Field61  Like '%Pregnancy%Related%'

Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)                                   
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   

/*************************************************************************                                      
#2. Error out Future Events.                         
Notes: No future dates will be sent.  The begin date of the leave will be sent when it is equal              
to or less than the reporting date.                                                                                    
*************************************************************************/   
Set  @varLogMsg = 'Error out Future Events'  

Update D                   
	Set mapErrorCode = '90',                             
    Field40 = 90,
    Field42 = 90,
    Field50 = @varLogMsg    
From DataIOGenericFMLA D                                                                 
Where D.mapJobID = @intJobID                                
And (
	ISNULL(CAST (Field4  AS DATE),@dteRunDate)  > @dteRunDate  
	)
And D.mapRecordType = 'D'                                             
And D.mapDirectionFlag = 0                                                                                   
And D.mapErrorCode Is Null                                                            

Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)                                   
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   

/*************************************************************************                                      
#6. Error out previous type when more than one Close record  
Notes:                                                                                  
*************************************************************************/ 
Set  @varLogMsg = 'Error out Multi Closed Rows'  

Select KeyField1, KeyField2, KeyField3, mapActionCode, CONVERT(VARCHAR(10), Cast(Field38 AS DATE), 112) as BeginDate,
	ROW_NUMBER() OVER(PARTITION BY KeyField1 ORDER BY  CONVERT(VARCHAR(10), Cast(Field38 AS DATE), 112) Desc) AS RowNumber
into #TempClosed 
From DataIOGenericFMLA 
Where MapJobID = @intJobID
AND mapErrorCode Is Null 
--AND isnull(mapActionCode,'') in ('C','N')
AND KeyField3 Like '%Closed%'

Update D                         
	Set mapErrorCode = '98',                                                                                      
    Field40 = 98,                                                                     
    Field50 = @varLogMsg    
From DataIOGenericFMLA D  
	
	Join #TempClosed T
	On  T.KeyField1 = D.KeyField1  
    And T.KeyField2 = D.KeyField2                                                                               
	And T.KeyField3 = D.KeyField3 
	And T.RowNumber > 1

Where D.mapJobID = @intJobID                                                                                 
And D.mapRecordType = 'D'                                             
And D.mapDirectionFlag = 0                                                                                      
And D.mapErrorCode Is Null
-- And D.mapActionCode Is not Null
and D.KeyField3 Like '%Closed%' 

/**************************************************************************************************************
**************************************************************************************************************/
 
End Try

Begin Catch
	Select @varSPName = OBJECT_NAME(@@PROCID)
		 
	-- Store the Error Message in the var 
	Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar) 
		 
	--This will Raise the Error with the SP Name :: Error Message Set Above 
	Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'') 
		 
	/************************************************************************* 
	Log Error and Conclude Job Logging to mapDataProcessorMonitor 
	*************************************************************************/ 
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0,0 
		 
	RaisError(@varMessage, 16, 1) 
End Catch

End

go
dba.stagetodbo
go
