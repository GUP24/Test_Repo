Create Procedure stage.sp_TCS_JobLogic_MaryKay_FML                                                                                                
      (                                                                                                
       @intClientID  as int,                                                                                                
       @intJobID  as int,                                                                                                
       @intSystemID  as int,                                                                                                
       @intJobRunLogID  as int,                                                                                                
       @intTestMode  as int,                                                                                                
       @intAuditMode  as int,                                                                                                
       @intTrackChanges as int                                                                                               
      )                                                                                                
                                                                                                
                                                                                                
As                                                                                                
Begin 
 
/****************************************************************** 
Purpose : This Proc will run FML job-specific logic for Mary Kay 
 
Inputs : ClientID 
  JobID 
  TestMode 
  AuditMode 
  TrackChanges 
 
Returns : None 
 
Authors : Ray Shannon  15-August-2016 
 
History : 
 
Notes : New Feed QC #206338 
 
*******************************************************************/ 
 
Declare @intError    int 
Declare @varMessage    varchar(255) 
Declare @varSPName    varchar(50) 
 
Declare @varStoredProc   varchar(200) 
Declare @varLogMsg    varchar(500) 
Declare @vcRegValue    varchar(255) 
Declare @dteRunDate    DateTime 
Declare @dteReportingPeriodStart  DateTime 
Declare @dteReportingPeriodEnd   DateTime 
Declare @key     varchar(30) 
 
 
DECLARE @intCountOfDetailRecords   int 
 
/* 
 Declare @intClientID  int 
 Declare @intJobID   int 
 Declare @intJobRunLogID  int 
 Declare @intTestMode  int 
 Declare @intAuditMode  int 
 Declare @intTrackChanges int 
 
 Set  @intClientID  = 20036 
 SET @intJobID  = 3407 
 SET @intJobRunLogID  = -1 
 SET @intTestMode   = 1 
 SET @intAuditMode  = 0 
 SET @intTrackChanges = 0 
*/ 
Begin Try 
 
Set @varStoredProc = object_name(@@procid)
 
/****************************************************************** 
  Set Run Date 
*******************************************************************/ 
Set @varLogMsg = 'Set Run Date' 
 
Exec sp_mapGetDBRegValue @intClientID, 
      @intJobID, 
	  'JobRunDate', 
      @vcRegValue OUTPUT 
 
If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0) 
Begin 
 Set @dteRunDate = convert(datetime,convert(varchar(8),getdate(),112))
End 
Else 
Begin 
 Set @dteRunDate = Convert (DateTime, @vcRegValue) 
End 
 
SET @vcRegValue = NULL 
 
/* 
   Set Reporting Period Start/End 
   to be 30 days in the past from run date 
*/ 
SET @dteReportingPeriodEnd =DATEADD(DAY,-1,@dteRunDate) 
SET @dteReportingPeriodStart =DATEADD(DAY,-30,@dteReportingPeriodEnd) 
 
 
SET @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(8), @dteRunDate, 112) 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 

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
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

 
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
				Ev.EventID,
				CLI.DisabilityBeginDate
Into #TmpLTDClaims
From DataIOClaim CL
Inner Join DataIOClaimantInfo CLI
   On  CLI.SubscriberID = CL.SubscriberID
                And CLI.ClaimID = CL.ClaimID
                And CLI.mapJobID = CL.mapJobID
 Inner Join DataIOMember ME 
     On CL.SubscriberID = ME.SubscriberID 
   And CL.mapJobID = ME.mapJobID 
 Inner Join DataIOFMLEmployee Emp 
  On Emp.mapJobID = CLI.mapJobID 
   And EMP.TaxPayerID = Replace (Me.SSN,'-','') 
 Inner Join DataIOLTDClaimCoverage LTD 
  On CL.ClaimID = LTD.ClaimID 
   And CL.mapJobID = LTD.mapJobID
   inner join DataIOFMLEvent Ev
	ON Emp.mapJobID   = Ev.mapJobID      
	AND emp.mapJobRunLogID = ev.mapJobRunLogID                                                                           
	And  Emp.PartyID   = Ev.EmployeePartyID    

Left Join DataIOClaimStatus CS
        On    CS.mapjobid = CL.mapJobId
        And   CS.ClaimId = LTD.ClaimId
 

Where CL.mapJobID = @intJobID
                And CL.AdminAreaCode = 'LTD'
				AND (ClaimStatusTypeCode = 'Advpay' or ClaimStatusTypeCode = 'PAYINP') 

Set @varLogMsg = @varLogMsg + ' - Record Count: ' + Cast (@@RowCount As VarChar(10))
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

 
/****************************************************************** 
 Detail Record Mapping - Build Approved Leave List 
*******************************************************************/ 
Set @varLogMsg = 'Detail Record Mapping - Build Approved Leave List' 
 
Select Distinct 
 LPPS.EventID, 
 LPPS.PeriodID, 
 Min(L.PeriodTypeCode) as PeriodTypeCode, 
 SubString (Max (Right ('0000' + Cast (LPPS.PeriodID As VarChar(3)),4) 
 + case
	when STDC.LeaveStatus is not null
		then case STDC.LeaveStatus
			  When 'Approved' Then '6'+STDC.LeaveStatus 
			  When 'APPROVED-NON COUNT' Then '5Approved' 
			  When 'Pending' Then '4'+STDC.LeaveStatus
			  When 'Cancelled' Then '3'+STDC.LeaveStatus 
			  When 'Denied' Then '2'+STDC.LeaveStatus 
			  When 'Cancelled-Error' Then '1Cancelled' 
			end
	else Case LPPS.ProtectionStatusDescription 
			  When 'Approved' Then '6'+LPPS.ProtectionStatusDescription 
			  When 'APPROVED-NON COUNT' Then '5Approved' 
			  When 'Pending' Then '4'+LPPS.ProtectionStatusDescription 
			  When 'Cancelled' Then '3'+LPPS.ProtectionStatusDescription 
			  When 'Denied' Then '2'+LPPS.ProtectionStatusDescription 
			  When 'Cancelled-Error' Then '1Cancelled' 
			End
 end),6,25) As LeaveStatus, 
--SubString (Max (Right ('0000' + Cast (LPPS.PeriodID As VarChar(3)),4) + Case LPPS.ProtectionStatusDescription 
--  When 'Approved' Then '6'+LPPS.ProtectionStatusDescription 
--  When 'APPROVED-NON COUNT' Then '5Approved' 
-- When 'Pending' Then '4'+LPPS.ProtectionStatusDescription 
--  When 'Cancelled' Then '3'+LPPS.ProtectionStatusDescription 
--  When 'Denied' Then '2'+LPPS.ProtectionStatusDescription 
--  When 'Cancelled-Error' Then '1Cancelled' 
--  Else '4Pending' 
-- End),6,25) As LeaveStatus, 
 L.BeginDate, 
 L.EndDate, 
 0 As CurrentLeave, 
 0 As EarliestLeave, 
 0 As EarliestReduced 
Into #TmpLeaveStatus 
From DataIOFMLLeaveProtectionStatus LPPS 
 Inner Join DataIOFMLLeave L 
  On L.mapJobId = LPPS.mapJobId 
  And L.EventID  = LPPS.EventID 
  And L.PeriodID = LPPS.PeriodID 
  And L.mapErrorCode Is Null 
 inner join DataIOFMLEvent Ev
	ON L.mapJobID = Ev.mapJobID                                                                   
	AND L.EventID = Ev.EventID  
 Left Join #STDClaim STDC 
	on STDC.mapJobID =  L.mapJobID 
	And L.EventID  = STDC.EventID
	And L.PeriodID = STDC.PeriodID

Left Join #TmpLTDClaims LTD
	On LTD.EventID = Ev.EventID
     And ABS (DateDiff (day,LTD.LastWorkDate,Ev.LastWorkDate)) < 7
Where LPPS.mapJobID = @intJobID 
and ((STDC.LeaveStatus is not null
		and STDC.LeaveStatus Like '%Approved%')
	or (STDC.LeaveStatus is null
		and LPPS.ProtectionStatusDescription Like '%Approved%'))

 --And ( LPPS.ProtectionStatusDescription Like '%Approved%') 
 And L.PeriodTypeCode in ('Full','RED') 
Group By 
 LPPS.EventID, 
 LPPS.PeriodID, 
 L.BeginDate, 
 L.EndDate 
 
 
Update #TmpLeaveStatus 
Set CurrentLeave = 1 
From #TmpLeaveStatus T 
Where T.EndDate = (Select max (T2.EndDate) From #TmpLeaveStatus T2 Where T2.EventID = T.EventID) 
 
Update #TmpLeaveStatus                        Set EarliestLeave = 1 
From #TmpLeaveStatus T 
Where T.EndDate = (Select min (T2.EndDate) From #TmpLeaveStatus T2 Where T2.EventID = T.EventID) 
 
Update #TmpLeaveStatus 
Set EarliestReduced = 1 
From #TmpLeaveStatus T 
Where T.PeriodID = (Select min (T2.PeriodId) From #TmpLeaveStatus T2 Where T2.EventID = T.EventID AND T2.PeriodTypeCode = 'RED') 
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
 
/****************************************************************** 
 Detail Record Mapping - Build Denied Leave List 
*******************************************************************/ 
Set @varLogMsg = 'Detail Record Mapping - Build Approved Leave List' 
 
Select Distinct 
 LPPS.EventID, 
 LPPS.PeriodID, 
 Min(L.PeriodTypeCode) as PeriodTypeCode, 
 SubString (Max (Right ('0000' + Cast (LPPS.PeriodID As VarChar(3)),4) 
 + case
	when STDC.LeaveStatus is not null
		then case STDC.LeaveStatus
			  When 'Approved' Then '6'+STDC.LeaveStatus 
			  When 'APPROVED-NON COUNT' Then '5Approved' 
			  When 'Pending' Then '4'+STDC.LeaveStatus
			  When 'Cancelled' Then '3'+STDC.LeaveStatus 
			  When 'Denied' Then '2'+STDC.LeaveStatus 
			  When 'Cancelled-Error' Then '1Cancelled' 
			end
	else Case LPPS.ProtectionStatusDescription 
			  When 'Approved' Then '6'+LPPS.ProtectionStatusDescription 
			  When 'APPROVED-NON COUNT' Then '5Approved' 
			  When 'Pending' Then '4'+LPPS.ProtectionStatusDescription 
			  When 'Cancelled' Then '3'+LPPS.ProtectionStatusDescription 
			  When 'Denied' Then '2'+LPPS.ProtectionStatusDescription 
			  When 'Cancelled-Error' Then '1Cancelled' 
			End
 end),6,25) As LeaveStatus, 
--SubString (Max (Right ('0000' + Cast (LPPS.PeriodID As VarChar(3)),4) + Case LPPS.ProtectionStatusDescription 
--  When 'Approved' Then '6'+LPPS.ProtectionStatusDescription 
--  When 'APPROVED-NON COUNT' Then '5Approved' 
-- When 'Pending' Then '4'+LPPS.ProtectionStatusDescription 
--  When 'Cancelled' Then '3'+LPPS.ProtectionStatusDescription 
--  When 'Denied' Then '2'+LPPS.ProtectionStatusDescription 
--  When 'Cancelled-Error' Then '1Cancelled' 
--  Else '4Pending' 
-- End),6,25) As LeaveStatus, 
 L.BeginDate, 
 L.EndDate, 
 0 As CurrentLeave, 
 0 As EarliestLeave, 
 0 As EarliestReduced 
Into #TmpLeaveStatusDen
From DataIOFMLLeaveProtectionStatus LPPS 
 Inner Join DataIOFMLLeave L 
  On L.mapJobId = LPPS.mapJobId 
  And L.EventID  = LPPS.EventID 
  And L.PeriodID = LPPS.PeriodID 
  And L.mapErrorCode Is Null 
 inner join DataIOFMLEvent Ev
	ON L.mapJobID = Ev.mapJobID                                                                   
	AND L.EventID = Ev.EventID  
 Left Join #STDClaim STDC 
	on STDC.mapJobID =  L.mapJobID 
	And L.EventID  = STDC.EventID
	And L.PeriodID = STDC.PeriodID

Left Join #TmpLTDClaims LTD
	On LTD.EventID = Ev.EventID
     And ABS (DateDiff (day,LTD.LastWorkDate,Ev.LastWorkDate)) < 7
Where LPPS.mapJobID = @intJobID 
	And L.PeriodTypeCode in ('Full','RED') 
Group By 
 LPPS.EventID, 
 LPPS.PeriodID, 
 L.BeginDate, 
 L.EndDate 
 
 
Update #TmpLeaveStatusDen 
Set CurrentLeave = 1 
From #TmpLeaveStatusDen T 
Where T.EndDate = (Select max (T2.EndDate) From #TmpLeaveStatusDen T2 Where T2.EventID = T.EventID) 
 
Update #TmpLeaveStatusDen                        Set EarliestLeave = 1 
From #TmpLeaveStatusDen T 
Where T.EndDate = (Select min (T2.EndDate) From #TmpLeaveStatusDen T2 Where T2.EventID = T.EventID) 
 
Update #TmpLeaveStatusDen 
Set EarliestReduced = 1 
From #TmpLeaveStatusDen T 
Where T.PeriodID = (Select min (T2.PeriodId) From #TmpLeaveStatus T2 Where T2.EventID = T.EventID AND T2.PeriodTypeCode = 'RED') 
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
 
/****************************************************************** 
 Detail Record Mapping - Build Full Leave List 
*******************************************************************/ 
Set @varLogMsg = 'Detail Record Mapping - Build Full Leave List' 
 
Select Distinct 
 LPPS.EventID, 
 LPPS.PeriodID, 
 Min(L.PeriodTypeCode) as PeriodTypeCode, 
 SubString (Max (Right ('0000' + Cast (LPPS.PeriodID As VarChar(3)),4) 
 + case
	when STDC.LeaveStatus is not null
		then case STDC.LeaveStatus
			  When 'Approved' Then '6'+STDC.LeaveStatus 
			  When 'APPROVED-NON COUNT' Then '5Approved' 
			  When 'Pending' Then '4'+STDC.LeaveStatus 
			  When 'Cancelled' Then '3'+STDC.LeaveStatus 
			  When 'Denied' Then '2'+STDC.LeaveStatus 
			  When 'Cancelled-Error' Then '1Cancelled' 
			end
	else Case LPPS.ProtectionStatusDescription 
			  When 'Approved' Then '6'+LPPS.ProtectionStatusDescription 
			  When 'APPROVED-NON COUNT' Then '5Approved' 
			  When 'Pending' Then '4'+LPPS.ProtectionStatusDescription 
			  When 'Cancelled' Then '3'+LPPS.ProtectionStatusDescription 
			  When 'Denied' Then '2'+LPPS.ProtectionStatusDescription 
			  When 'Cancelled-Error' Then '1Cancelled' 
			End
 end),6,25) As LeaveStatus, 
 L.BeginDate, 
 L.EndDate, 
 0 As CurrentLeave, 
 0 As EarliestLeave 
Into #TmpFullLeave 
 
From DataIOFMLLeaveProtectionStatus LPPS 
 Inner Join DataIOFMLLeave L 
  On L.mapJobId = LPPS.mapJobId 
  And L.EventID  = LPPS.EventID 
  And L.PeriodID = LPPS.PeriodID 
  And L.mapErrorCode Is Null 
 inner join DataIOFMLEvent Ev
	ON L.mapJobID = Ev.mapJobID                                                                   
	AND L.EventID = Ev.EventID  
 Left Join #STDClaim STDC 
	on STDC.mapJobID =  L.mapJobID 
	And L.EventID  = STDC.EventID
	And L.PeriodID = STDC.PeriodID

Left Join #TmpLTDClaims LTD
	On LTD.EventID = Ev.EventID
     And ABS (DateDiff (day,LTD.LastWorkDate,Ev.LastWorkDate)) < 7

Where LPPS.mapJobID = @intJobID 
 And L.PeriodTypeCode in ('Full','RED') 
 
Group By 
 LPPS.EventID, 
 LPPS.PeriodID, 
 L.BeginDate, 
 L.EndDate 
 
 
 
Update #TmpFullLeave 
Set CurrentLeave = 1 
From #TmpFullLeave T 
Where T.EndDate = (Select max (T2.EndDate) From #TmpFullLeave T2 Where T2.EventID = T.EventID) 
 
Update #TmpFullLeave 
Set EarliestLeave = 1 
From #TmpFullLeave T 
Where T.EndDate = (Select min (T2.EndDate) From #TmpFullLeave T2 Where T2.EventID = T.EventID) 
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
 
/****************************************************************** 
 Detail Record Mapping - Build Classification Earliest Dates Leave List 
*******************************************************************/ 
Set @varLogMsg = 'Detail Record Mapping - Build Classification Earliest Dates Leave List' 
 

;with cte as
(
	select LPPS.EventID,
		L.PeriodID,
		convert(datetime,L.BeginDate) as BeginDate,
		convert(datetime,L.EndDate) as EndDate,
		L.ClassificationID
	From DataIOFMLLeaveProtectionStatus LPPS 
	 Inner Join DataIOFMLLeave L 
	  On L.mapJobId = LPPS.mapJobId 
	  And L.EventID  = LPPS.EventID 
	  And L.PeriodID = LPPS.PeriodID 
	  And L.mapErrorCode Is Null 
 
	Where LPPS.mapJobID = @intJobID 
	 And ( LPPS.ProtectionStatusDescription Like '%Approved%') 
	 And L.PeriodTypeCode in ('Full','RED') 

)

select distinct EventID,
		convert(datetime,min(BeginDate)) as BeginDate,
		convert(datetime,max(EndDate)) as EndDate,
		ClassificationID
into #TmpLeaveClassification
from cte c
group by EventID,
		ClassificationID

--Select Distinct 
-- LPPS.EventID, 
-- Min(L.BeginDate) as BeginDate, 
-- L.ClassificationID 
--Into #TmpLeaveClassification 
 
--From DataIOFMLLeaveProtectionStatus LPPS 
-- Inner Join DataIOFMLLeave L 
--  On L.mapJobId = LPPS.mapJobId 
--  And L.EventID  = LPPS.EventID 
--  And L.PeriodID = LPPS.PeriodID 
--  And L.mapErrorCode Is Null 
 
--Where LPPS.mapJobID = @intJobID 
-- And ( LPPS.ProtectionStatusDescription Like '%Approved%') 
-- And L.PeriodTypeCode in ('Full','RED') 
 
--Group By 
-- LPPS.EventID, 
-- L.ClassificationID 
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 

/******************************************************************* 
Detail Record Mapping - Build a temp table of latest Pending records sent 
Added as rev 14 requirement. 
*******************************************************************/ 
Set @varLogMsg = 'Detail Record Mapping - build Latest Pending Records Sent List' 
 
Select 
   Field2, 
   Field5, 
   Replace(Keyfield1, convert(varchar(50),convert(int,Field2  )) , '') as PeriodID,
   Row_Number() Over ( Partition By Field2 Order By mapDataChangeDate Desc) As Latest 
Into #TmpPENDates 
 
From ArchiveDataIOGenericFMLAHistory AH 
 
Where AH.mapJobId = @intJobID 
   And AH.KeyField3 = 'PEN' 
   And AH.mapActionCode In ('N','C') 
   And AH.mapErrorCode Is Null 
 
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
 

 select EventID,
	convert(datetime,max(BeginDate)) as BeginDate
 into #MaxBeginDates
 from dataiofmlLeave lv
 where lv.mapjobid = @intJobID
 group by EventID

 select lv.EventID,
	lv.PeriodID
into #MaximumLeavePeriods
 from dataiofmlLeave lv
	inner join #maxBeginDates mb
		on lv.eventID = mb.eventID
			and lv.BeginDate = mb.BeginDate
where lv.mapjobid = @intJobID



/******************************************************************* 
Detail Record Mapping - Build a temp table of latest Approved records sent 
Added as rev 17 new requirement. 
*******************************************************************/ 
Set @varLogMsg = 'Detail Record Mapping - build Latest Approved Records Sent List' 
 
Select 
   Field2, 
   Field5, 
   Replace(Keyfield1, convert(varchar(50),convert(int,Field2  )) , '') as PeriodID,
   Row_Number() Over ( Partition By Field2 Order By mapDataChangeDate Desc) As Latest 
Into #TmpAPRDates 
 
From ArchiveDataIOGenericFMLAHistory AH 
 	inner join #MaximumLeavePeriods MLP
		on Replace(Keyfield1, convert(varchar(50),convert(int,Field2  )) , '') = MLP.PeriodID
			and convert(int,AH.Field2) = MLP.EventID

Where AH.mapJobId = @intJobID 
   And AH.KeyField3 not in ( 'PEN' ,'DEN','CNL')
   And AH.mapActionCode In ('N','C') 
   And AH.mapErrorCode Is Null 
 


Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 


/******************************************************************* 
Detail Record Mapping - Build a temp table of latest Denied records sent 
Added as rev 17 new requirement. 
*******************************************************************/ 
Set @varLogMsg = 'Detail Record Mapping - build Latest Denied Records Sent List' 
 
Select 
   Field2, 
   Field5, 
   Replace(Keyfield1, convert(varchar(50),convert(int,Field2  )) , '') as PeriodID,
   Row_Number() Over ( Partition By Field2 Order By mapDataChangeDate Desc) As Latest 
Into #TmpDENDates 
 
From ArchiveDataIOGenericFMLAHistory AH 
 
Where AH.mapJobId = @intJobID 
   And AH.KeyField3 in ( 'DEN')
   And AH.mapActionCode In ('N','C') 
   And AH.mapErrorCode Is Null 
 
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 



/************************************************* 
Detail Record Mapping - Building STD Temp Tables 
*************************************************/ 
 
Set @varLogMsg = 'Detail Record Mapping - Building STD Temp Tables' 
 
Select 
 L.EventID, 
 L.PeriodID, 
 convert(datetime,L.BeginDate) as BeginDate, 
 L.CurrentStatus, 
 Null as LastDate 
into #TmpSTDFMLLastBeginDate 
 
From DataIOFMLLeave L 
Inner Join DataIOFMLRefLeaveClassification CL 
   On CL.mapJobId = L.mapJobId 
   And CL.ClassificationID = L.ClassificationID 
 
Where L.mapJobID = @intJobID 
AND CL.LongDescription like ('STD%')     -- AND CL.LongDescription like ('STD/FML%') 
and L.PeriodTypeCode = 'FULL' 
AND L.CurrentStatus = 'Approved' 
 
 
Update #TmpSTDFMLLastBeginDate 
Set LastDate = 1 
 
From #TmpSTDFMLLastBeginDate T 
 
Where T.PeriodID = (Select max (T2.PeriodId) From #TmpSTDFMLLastBeginDate T2 Where T2.EventID = T.EventID) 

 
Select 
 C.ClaimID, 
 L.EventID, 
 L.PeriodID, 
 convert(datetime,L.BeginDate) as BeginDate, 
 convert(datetime,L.EndDate) as EndDate,
 L.CurrentStatus, 
 Null as FirstDate, 
 L.ClassificationID,
 E.OpenLeaveIndicatorCode
Into #TmpSTDBeginDate1  
 
From DataIOFMLLeave L 
Inner Join DataIOFMLEventSTDClaim C 
 on L.mapJobID = C.mapJobID and 
 L.EventID = C.EventID 
Inner Join DataIOClaimStatus CS 
 On CS.ClaimId = C.ClaimId 
 And CS.mapJobId = C.mapJobID 
 And Convert(VarChar, CS.BeginRowDate,112)<= @dteRunDate 
   And Convert(VarChar, CS.EndRowDate,112)>= @dteRunDate 
 inner Join DataIOFMLEvent E 
  On E.EventID =  L.EventID 
  And E.mapJobId = L.mapJobID 
  -- And E.OpenLeaveIndicatorCode = 'O' 
 
Where L.mapJobID = @intJobID 
and L.ClassificationID in (2,4098,2562,2050,514,4098) 
and PeriodTypeCode = 'FULL' 


Select T.*,
	ROW_NUMBER() OVER(PARTITION BY T.EventID  ORDER BY Cast(T.BeginDate as Date), T.PeriodID ASC ) -

	ROW_NUMBER() OVER(PARTITION BY T.EventID, Case when Cont1.EventID is not null then 'Yes' Else cast(T.PeriodID as Varchar) End
	ORDER BY Cast(T.BeginDate as Date) ASC ) AS GroupNumber
 into #TmpSTDBeginDate2
 from #TmpSTDBeginDate1 T
 Left Join  #TmpSTDBeginDate1 as Cont1 On
		Cont1.EventID = T.EventID
	and (
		Dateadd(day,1,Cast(Cont1.EndDate as Date)) = Cast(T.BeginDate as Date)
		or
		Dateadd(day,1,Cast(T.EndDate as Date)) = Cast(Cont1.BeginDate as Date)
		)

 
 Select
	ClaimID,	
	EventID,
	Min(PeriodID) as PeriodID,	
	Min(BeginDate) as BeginDate,	
	Max(EndDate) as EndDate,	
	--CurrentStatus,	
	FirstDate,	
	--ClassificationID,
	OpenLeaveIndicatorCode
into #TmpSTDBeginDate
from #TmpSTDBeginDate2
Group by 	
	ClaimID,	
	EventID,
	--CurrentStatus,	
	FirstDate,	
	--ClassificationID,
	OpenLeaveIndicatorCode,
	GroupNumber

Drop table #TmpSTDBeginDate1
Drop table #TmpSTDBeginDate2

Update #TmpSTDBeginDate 
	Set FirstDate = 1 
	From #TmpSTDBeginDate T 
		Join (Select EventID, Max(BeginDate) as BeginDate From #TmpSTDBeginDate Group by EventID) T2
		On T.EventID = T2.EventID
		And T.BeginDate =  T2.BeginDate
 
--Update #TmpSTDBeginDate 
--Set FirstDate = 1 
--From #TmpSTDBeginDate T 
--Where T.BeginDate = (Select Min (T2.BeginDate) 
--					From #TmpSTDBeginDate T2 
--						join #TmpSTDFMLLastBeginDate FML 
--							On FML.EventID = T2.EventID 
--								and FML.LastDate = 1 
--					Where T2.EventID = T.EventID 
--						and T2.BeginDate <= FML.BeginDate 
--						-- and T2.BeginDate >= FML.BeginDate 
--					) 
 
--Update #TmpSTDBeginDate 
--Set FirstDate = 1 
--From #TmpSTDBeginDate T 
--Where T.BeginDate = (Select Min (T2.BeginDate) 
--					From #TmpSTDBeginDate T2 
--					Where T2.EventID = T.EventID) 
--						and T.EventID not in 
--							(Select EventID  
--							from #TmpSTDBeginDate 
--							where FirstDate = 1) 
 
Select 
 C.ClaimID, 
 L.EventID, 
 L.PeriodID, 
 convert(datetime,L.BeginDate) as BeginDate, 
 L.CurrentStatus, 
 Null as FirstDate, 
 L.ClassificationID 
into #TmpSTDApproved 
 
From DataIOFMLLeave L 
Inner Join DataIOFMLEventSTDClaim C 
 on L.mapJobID = C.mapJobID and 
 L.EventID = C.EventID 
Inner Join DataIOClaimStatus CS 
 On CS.ClaimId = C.ClaimId 
 And CS.mapJobId = C.mapJobID 
 And Convert(VarChar, CS.BeginRowDate,112)<= @dteRunDate 
   And Convert(VarChar, CS.EndRowDate,112)>= @dteRunDate
 inner Join DataIOFMLEvent E 
  On E.EventID =  L.EventID 
  And E.mapJobId = L.mapJobID 
  And E.OpenLeaveIndicatorCode = 'O' 
 
Where L.mapJobID = @intJobID 
and L.ClassificationID in (2,4098,2562,2050,514,4098) 
and PeriodTypeCode = 'FULL' 
and L.CurrentStatus in ('Approved') 
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/********************************************** 
Detailed Record Mapping - Build Pending List 
 Only utilized in the #22 RFL/RFL 
 
 ***********************************************/ 
 Set @varLogMsg = ' Detailed Record Mapping - Build Pending List' 
 
Select Distinct 
 LPPS.EventID, 
 LPPS.PeriodID, 
 Min(L.PeriodTypeCode) as PeriodTypeCode, 
 SubString (Max (Right ('0000' + Cast (LPPS.PeriodID As VarChar(3)),4) + Case LPPS.ProtectionStatusDescription 
  When 'Approved' Then '6'+LPPS.ProtectionStatusDescription 
  When 'APPROVED-NON COUNT' Then '5Approved' 
 When 'Pending' Then '4'+LPPS.ProtectionStatusDescription 
  When 'Cancelled' Then '3'+LPPS.ProtectionStatusDescription 
  When 'Denied' Then '2'+LPPS.ProtectionStatusDescription 
  When 'Cancelled-Error' Then '1Cancelled' 
  Else '4Pending' 
 End),6,25) As LeaveStatus, 
 L.BeginDate, 
 L.EndDate, 
 0 As CurrentLeave, 
 0 As EarliestLeave, 
 0 As EarliestReduced 
Into #TmpLeavePENStatus 
From DataIOFMLLeaveProtectionStatus LPPS 
 Inner Join DataIOFMLLeave L 
  On L.mapJobId = LPPS.mapJobId 
  And L.EventID  = LPPS.EventID 
  And L.PeriodID = LPPS.PeriodID 
  And L.mapErrorCode Is Null 
Where LPPS.mapJobID = @intJobID 
 And ( LPPS.ProtectionStatusDescription Like '%Pending%') 
 And L.PeriodTypeCode in ('Full','RED') 
Group By 
 LPPS.EventID, 
 LPPS.PeriodID, 
 L.BeginDate, 
 L.EndDate 
 
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
/****************************************************************** 
1. If there is an approved LTD claim for an employee, send an action code of LTO 
 and a reason code of LTO when the first payment for the LTD claim is paid. 
 Use the EP+1 or USR EP+1 as the Effective date. 
*******************************************************************/ 
 
Set @varLogMsg = 'LTD - LTO/LTO - #1' 
 
 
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
 Field1,                        -- Employee Number (TCS)  (Field1) 
 Field2,                        -- Leave Event Number   (Field2) 
 Field3,    -- Employee First Name (Field3) 
 Field4,                        -- Employee Last Name   (Field4) 
 Field5,						-- Effective Date    (Field5) 
 Field6,                        -- File Action     (Field6) 
 Field7,                         -- File Action Reason   (Field7) 
 Field25							-- End Date
 
 ) 
SELECT DISTINCT 
 @intJobID,							-- mapJobID 
 @intJobRunLogID,					-- mapJobRunLogID 
 0,									-- mapDirectionFlag 
 @intSystemID,						-- mapSystemID 
 @intClientID,						-- mapClientID 
 'D',                               -- mapRecordType 
 NULL,                              -- mapActionCode 
 NULL,                              -- mapErrorCode 
 CAST(CS.ClaimId as Varchar),       -- KeyField1 
 'LTO',                             -- KeyField2 
 'LTO',                             -- KeyField3 
 RTRIM(EMP.EmployeeID),             -- Employee Number  (Field1) 
 RIGHT('00000000' + RTRIM(CS.ClaimId), 10),                -- EventID    (Field2) 
 ME.NameFirst,                                             -- First Name   (Filed3) 
 ME.NameLast,                                              -- Last Name   (Filed4) 
 Convert(VarChar(8),Cast(IsNull(DateAdd (Day,1,LTD.UserEliminationPeriodEndDate),DateAdd (Day,1, LTD.PlanEliminationPeriodEndDate)) AS DATETIME),112),               -- Effective Date  (Field5) 





 
 'LTO',								-- File Action 
 'LTO',								-- File Reason 
 convert(varchar(8),LTD.PlanMaximumDurationDate,112) -- End Date


From DataIOClaim C 
 Inner Join DataIOClaimantInfo CLI 
  On CLI.SubscriberID = C.SubscriberID 
   And CLI.ClaimID = C.ClaimID 
   And CLI.mapJobID = C.mapJobID 
 Inner Join DataIOClaimStatus CS 
On CS.ClaimId = C.ClaimId 
   And CS.mapJobId = C.mapJobID 
   And Convert(VarChar, CS.BeginRowDate,112)<= @dteRunDate 
  And Convert(VarChar, CS.EndRowDate,112)>= @dteRunDate 
 Inner Join DataIOMember ME 
     On C.SubscriberID = ME.SubscriberID 
   And C.mapJobID = ME.mapJobID 
 Inner Join DataIOFMLEmployee Emp 
  On Emp.mapJobID = CLI.mapJobID 
   And EMP.TaxPayerID = Replace (Me.SSN,'-','') 
 Inner Join DataIOLTDClaimCoverage LTD 
  On C.ClaimID = LTD.ClaimID 
   And C.mapJobID = LTD.mapJobID
/*-- commented out 01/28 as out of synch with Prod, Query for SME if required
 Inner Join DataIOClaimPaymentStatus CPS			
   On C.ClaimID = CPS.ClaimID 
   And C.mapJobID = CPS.mapJobID 
*/ 
WHERE C.mapJobID = @intJobID 
 And CS.ClaimStatusTypeCode = 'PAYINP' 
 And C.AdminAreaCode In ('LTD') 
/* -- commented out 01/28 as out of synch with Prod, Query for SME if required
 And Convert(VarChar(8),Cast(IsNull(DateAdd (Day,1,LTD.UserEliminationPeriodEndDate),DateAdd (Day,1, LTD.PlanEliminationPeriodEndDate)) AS DATETIME),112) <= @dteRunDate -- added for LTO not appearing 
And CPS.ClaimPaymentStatusCode in ('PAID') 
*/ 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
/****************************************************************** 
  FML Details Record Mapping  LOA PEN  #2 
 
Notes: If the Status of the first (period) leave row being sent on the file is pending then we will send 
  a LOA Action code and PEN reason code, the effective date that will be sent is the begin date of the 
  pending leave period.(please note that it is possible that the first row sent for a leave event will 
  be approved by the time we send it on the file for the first time, so the pending row may never be sent) 
*******************************************************************/ 
Set @varLogMsg = 'FML Details Record Mapping - LOA PEN' 
 
 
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
 Field1,                         -- Employee Number    (Field1) 
 Field2,              -- Leave Event Number   (Field2) 
 Field3,                         -- Employee First Name   (Field3) 
 Field4,                         -- Employee Last Name   (Field4) 
 Field5,                         -- Effective Date    (Field5) 
 Field6,                         -- File Action     (Field6) 
 Field7,                         -- File Action Reason   (Field7) 
 Field25,                         -- EndDate (Field25) 
 Field8,                         -- Return to work date (Field8) 
 Field9,                         -- Return to work status  (Field9) 
 Field10,                        -- End Date      (Field 10) - For reference 
 Field50                         -- Period Type Code 
 
 ) 
SELECT DISTINCT 
 @intJobID,							-- mapJobID 
 @intJobRunLogID,					-- mapJobRunLogID 
 0,									-- mapDirectionFlag 
 @intSystemID,                      -- mapSystemID 
 @intClientID,                      -- mapClientID 
 'D',								-- mapRecordType 
 NULL,								-- mapActionCode 
 NULL,								-- mapErrorCode 
 CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar),            -- KeyField1 
 'LOA',								-- KeyField2 
 'PEN',								-- KeyField3 
 RTRIM(Emp.EmployeeID),             -- Employee Number  (Field1) 
 RIGHT('00000000' + RTRIM(Ev.EventID), 10),                 -- EventID    (Field2) 
 Emp.FirstName,                     -- First Name   (Filed3) 
 Emp.LastName,                      -- Last Name   (Filed4) 
 CONVERT(VARCHAR(8),CAST(Lv.BeginDate AS DATETIME),112),             -- Effective Date  (Field5) 
 'LOA',								-- File Action   (Field6) 
 'PEN',								-- File Reason   (Field7) 
 CONVERT(VARCHAR(8),CAST(Lv.EndDate AS DATETIME),112),             -- End Date  (Field25) 
 Case 
 When Ev.RTWDateTypeCode in ('C','V') Then CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112) END,  -- Return To Work Date (Field8) 
 Case 
 WHEN Ev.RTWDateTypeCode in ('C') THEN 'Confirmed' 
 WHEN Ev.RTWDateTypeCode in ('V') THEN 'Verified' END,              -- Return To Work Status (Field9) 
 CONVERT(VARCHAR(8),CAST(Lv.EndDate AS DATETIME),112),              -- End Date      (Field 10) 
 Lv.PeriodTypeCode													-- Period Type Code 
 
FROM DataIOFMLEvent Ev 
 INNER JOIN DataIOFMLEmployee Emp 
  On Emp.mapJobID   = Ev.mapJobID 
  And  Emp.PartyID   = Ev.EmployeePartyID 
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl 
 ON  Rfl.ID    = Ev.ReasonForLeaveID 
  AND  Rfl.mapJobID  = @intJobID 
 INNER JOIN #TmpFullLeave CTLS 
  on CTLS.EventID = Ev.EventID 
  --AND CTLS.CurrentLeave = 1 
 INNER JOIN DataIOFMLLeave LV 
  ON LV.mapJobID = Emp.mapJobID 
  AND LV.EventID = Ev.EventID 
  AND LV.PeriodID = CTLS.PeriodID 
 
WHERE Emp.mapJobID = @intJobID 
 AND ISNULL(Emp.TaxPayerID,'') != '' 
 AND CTLS.LeaveStatus = 'Pending' 
 AND Not Exists (Select * 
    From #TmpLeaveStatus ETLS 
    Where ETLS.EventID = LV.EventID 
    AND ETLS.LeaveStatus = 'Approved' 
    And ETLS.PeriodID < Lv.PeriodID) 
 AND Not Exists (Select EventID from #TmpSTDBeginDate where EventID = Ev.EventID) 
 AND Not Exists (Select EventID from #TmpSTDFMLLastBeginDate where EventID = Ev.EventID) 
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 /****************************************************************** 
  STD Details Record Mapping  LOA PEN  #2 


 
Notes: If the Status of the first (period) leave row being sent on the file is pending then we will send 
  a LOA Action code and PEN reason code, the effective date that will be sent is the begin date of the 
  pending leave period.(please note that it is possible that the first row sent for a leave event will 
  be approved by the time we send it on the file for the first time, so the pending row may never be sent) 
*******************************************************************/ 
 
Set @varLogMsg = 'FML Details Record Mapping - LOA PEN' 
 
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
 Field1,										-- Employee Number    (Field1) 
 Field2,                                        -- Leave Event Number   (Field2) 
 Field3,                                        -- Employee First Name   (Field3) 
 Field4,                                        -- Employee Last Name   (Field4) 
 Field5,										-- Effective Date    (Field5) 
 Field6,										-- File Action     (Field6) 
 Field7											-- File Action Reason   (Field7) 
 ) 
 
SELECT DISTINCT 
 @intJobID,                                     -- mapJobID 
 @intJobRunLogID,                               -- mapJobRunLogID 
 0,												-- mapDirectionFlag 
 @intSystemID,                                  -- mapSystemID 
 @intClientID,                                  -- mapClientID 
 'D',											-- mapRecordType 
 NULL,											-- mapActionCode 
 NULL,											-- mapErrorCode 
 CAST(SBD.EventID as Varchar),					-- KeyField1 
 'LOA',											-- KeyField2 
 'PEN',											-- KeyField3 
 RTRIM(EMP.EmployeeID) AS Subscriber,                       -- Employee Number  (Field1) 
 RIGHT('00000000' + RTRIM(SBD.EventID), 10),                -- EventID    (Field2) 
 ME.NameFirst,                                              -- First Name   (Field3) 
 ME.NameLast,                                               -- Last Name   (Field4) 
 Convert(VarChar(8),Cast(SBD.BeginDate AS DATETIME),112),   -- Effective Date  (Field5) 
 'LOA',											-- File Action 
 'PEN'											-- File Reason 
 
From DataIOClaim C 
  Inner Join DataIOClaimantInfo CLI 
   On CLI.SubscriberID = C.SubscriberID 
   And CLI.ClaimID = C.ClaimID 
   And CLI.mapJobID = C.mapJobID 
  Inner Join DataIOClaimStatus CS 
   On CS.ClaimId = C.ClaimId 
   And CS.mapJobId = C.mapJobID 
 And Convert(VarChar, CS.BeginRowDate,112)<= @dteRunDate 
   And Convert(VarChar, CS.EndRowDate,112)>= @dteRunDate
  Inner Join DataIOMember ME 
    On C.SubscriberID = ME.SubscriberID 
    And C.mapJobID = ME.mapJobID 
    Inner Join DataIOFMLEmployee Emp 
   On Emp.mapJobID = CLI.mapJobID 
   And EMP.TaxPayerID = Replace (Me.SSN,'-','') 
  Inner Join DataIOFMLRefLeaveClassification CL 
   On CL.mapJobId = C.mapJobID 
   --And CL.ClassificationID = Lv.ClassificationID 
  Inner Join DataIOSTDClaimCoverage STD 
   On C.ClaimID = STD.ClaimID 
   And C.mapJobID = STD.mapJobID 
  Inner Join #TmpSTDBeginDate SBD 
  ON SBD.ClaimID = STD.ClaimID 
  AND SBD.FirstDate = 1 
 
WHERE C.mapJobID = @intJobID 
 And C.AdminAreaCode In ('SIS','STD') 
 AND ClaimStatusEventCode in ('OP','NT') 
 AND CS.ClaimStatusTypeCode in ('DECPEN','MRINFO') 
  AND SBD.EventID Not in (Select EventID from #TmpSTDApproved) 
 --AND C.ClaimID Not in 
 -- (select ClaimID   from #TmpSTDBeginDate where Firstdate = 1) 
 
 /* may need to be entered 
 AND Not Exists (Select EventID from #TmpSTDBeginDate where EventID = Ev.EventID) 
 AND Not Exists (Select EventID from #TmpSTDFMLLastBeginDate where EventID = Ev.EventID) 
 */ 
 
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
  FML Details Record Mapping  LOA FCF  #3 
 
Notes: If an approved leave has a Leave Reason that is not EE Health, Newborn Paternity, Newborn Mother, 
Pregnancy Related, Adoption or Military and has a classification of FMLA and any other leave classification 
except Paid, send an Action of LOA and a reason of FCF with the effective date being the begin date of the earliest 
approved full leave period with that coding 
*******************************************************************/ 
 
Set @varLogMsg = 'LOA and FCF - FMLA except Paid' 
 
 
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
 Field1,										-- Employee Number (TCS)  (Field1) 
 Field2,                                        -- Leave Event Number   (Field2) 
 Field3,                                        -- Employee First Name   (Field3) 
 Field4,                                        -- Employee Last Name   (Field4) 
 Field5,                                        -- Effective Date    (Field5) 
 Field6,                                        -- File Action     (Field6) 
 Field7,                                        -- File Action Reason   (Field7) 
 Field8,                                        -- Return to work date   (Field8) 
 Field9,                                        -- Return to work status (Field9) 
 Field10,                                       -- End Date      (Field 10) 
 Field50                                        -- Period Type Code    (Field50) 
 ) 
SELECT DISTINCT 
 @intJobID,                                     -- mapJobID 
 @intJobRunLogID,                               -- mapJobRunLogID 
 
 0,                                             -- mapDirectionFlag 
 @intSystemID,                 -- mapSystemID 
 @intClientID,                                  -- mapClientID 
 'D',                                           -- mapRecordType 
 NULL,                            -- mapActionCode 
 NULL,                                          -- mapErrorCode 
 CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar),    -- KeyField1 
 'LOA',															-- KeyField2 
 'FCF',											-- KeyField3 
 RTRIM(Emp.EmployeeID),							-- Employee Number  (Field1) 
 RIGHT('00000000' + RTRIM(Ev.EventID), 10),     -- EventID    (Field2) 
 Emp.FirstName,									-- First Name   (Filed3) 
 Emp.LastName,									-- Last Name   (Filed4) 
 Convert(VARCHAR,CAST(ETLS.BeginDate AS DATETIME),112), -- Effective Date  (Field5) 
 'LOA',													-- File Action   (Field6) 
 'FCF',													-- File Reason   (Field7) 
 Case 
 When Ev.RTWDateTypeCode in ('C','V') Then CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112) END, -- Return To Work Date (Field8) 
  Case 
 WHEN Ev.RTWDateTypeCode in ('C') THEN 'Confirmed' 
 WHEN Ev.RTWDateTypeCode in ('V') THEN 'Verified' END,              -- Return To Work Status (Field9) 
CONVERT(VARCHAR(8),CAST(ETLS.BeginDate AS DATETIME),112),           -- End Date (Field10) 
Lv.PeriodTypeCode													-- Period Type (Field50) 
 
FROM DataIOFMLEvent Ev 
 INNER JOIN DataIOFMLEmployee Emp 
  On Emp.mapJobID   = Ev.mapJobID 
  And  Emp.PartyID   = Ev.EmployeePartyID 
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl 
  ON  Rfl.ID    = Ev.ReasonForLeaveID 
  AND  Rfl.mapJobID  = @intJobID 
 INNER JOIN #TmpLeaveStatus CTLS 
  on CTLS.EventID = Ev.EventID 
  --AND CTLS.CurrentLeave = 1 
 INNER JOIN DataIOFMLLeave LV 
  ON LV.mapJobID = Emp.mapJobID 
  AND LV.EventID = Ev.EventID 
  AND LV.PeriodID = CTLS.PeriodID 
 INNER JOIN #TmpLeaveClassification ETLS 
  on ETLS.EventID = Ev.EventID 
  And ETLS.ClassificationID = Lv.ClassificationID 
 Inner Join DataIOFMLLeaveProtectionStatus LPPS 
 On LV.mapJobId = LPPS.mapJobId 
 And LV.EventID  = LPPS.EventID 
 And LV.PeriodID = LPPS.PeriodID 
 AND LPPS.ProtectionStatusDescription = 'Approved' 
 And LV.mapErrorCode Is Null 
Left Outer Join DataIOFMLRefLeaveProtectionType LPT 
 On LPT.mapJobID = LPPS.mapJobId 
 And LPT.ProtectionTypeID = LPPS.ProtectionTypeID 
Inner Join DataIOFMLRefLeaveClassification CL 
   On CL.mapJobId = Ev.mapJobId 
   And CL.ClassificationID = Lv.ClassificationID 
 
WHERE Emp.mapJobID = @intJobID 
 AND ISNULL(Emp.TaxPayerID,'') != '' 
 AND CTLS.LeaveStatus = 'Approved' 
 AND CTLS.PeriodTypeCode = 'FULL' 
 AND Rfl.ShortDescription not in ('EE Health', 'Pregnancy-Related', 'Adoption', 'Military', 'Newborn/Paternity', 'Newborn/Mother','Newborn Paternity', 'Newborn Mother') 
 AND CL.LongDescription like ('%FMLA%') 
 AND CL.LongDescription not like ('%Paid%') 
 AND Not Exists (Select * From DataIOGenericFMLA FD2 
 Where FD2.mapJobID = Ev.mapJobID 
 AND FD2.KeyField1 = CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar) 
 AND FD2.KeyField2 = 'LOA' 
 AND FD2.KeyField3 != 'PEN') 
 
 
 
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
 
 
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


/****************************************************************** 
 
  FML Details Record Mapping  Military Protection  #4 
 
Notes: 4.	If an approved leave has a protection of Mary Kay Military Leave Training or Reserves, 
			send an Action of PLA and reason of MCL with the effective date being the begin date of the 
			earliest approved full leave period with that coding
*******************************************************************/ 
Set @varLogMsg = 'FML Details Record Mapping - PLA/MCL' 
 
 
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
 Field1,						-- Employee Number (TCS)  (Field1) 
 Field2,						-- Leave Event Number   (Field2) 
 Field3,						-- Employee First Name   (Field3) 
 Field4,						-- Employee Last Name   (Field4) 
 Field5,						-- Effective Date    (Field5) 
 Field6,						-- File Action  (Field6) 
 Field7,						-- File Action Reason   (Field7) 
 Field25,						-- End Date   (Field25) 
 Field8,						-- Return to work date   (Field8) 
 Field9,						-- Return to work status  (Field9) 
 Field10,                       -- End Date      (Field 10) 
 Field50,                       -- Period Type Code    (Field50) 
 Field51 
 ) 
SELECT DISTINCT 
 @intJobID,                     -- mapJobID 
 @intJobRunLogID,               -- mapJobRunLogID 
 0,								-- mapDirectionFlag 
 @intSystemID,                  -- mapSystemID 
 @intClientID,                  -- mapClientID 
 'D',							-- mapRecordType 
 NULL,							-- mapActionCode 
 NULL,							-- mapErrorCode 
 CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar),        -- KeyField1 
 
 'PLA',													-- KeyField2 
 'MCL',													-- KeyField3 
 RTRIM(Emp.EmployeeID),												-- Employee Number  (Field1) 
 RIGHT('00000000' + RTRIM(Ev.EventID), 10),							-- EventID    (Field2) 
 Emp.FirstName,														-- First Name (Filed3) 
 Emp.LastName,														-- Last Name   (Filed4) 
 Convert(VARCHAR,CAST(ETLS.BeginDate AS DATETIME),112),				-- Effective Date  (Field5) 
 'PLA' ,													-- File Action   (Field6) 
 'MCL',													-- File Reason   (Field7) 
 convert(varchar(8),ETLS.EndDate,112),					-- End Date (Field25)
 Case 
 When Ev.RTWDateTypeCode in ('C','V') Then CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112) END,-- Return To Work Date (Field8) 
  Case 
 WHEN Ev.RTWDateTypeCode in ('C') THEN 'Confirmed' 
 WHEN Ev.RTWDateTypeCode in ('V') THEN 'Verified' END,				-- Return To Work Status (Field9) 
 CONVERT(VARCHAR(8),CAST(Lv.EndDate AS DATETIME),112),				-- End Date (Field10) 
 Lv.PeriodTypeCode,													-- Period Type (Field50) 
 @varLogMsg 
 
FROM DataIOFMLEvent Ev 
 INNER JOIN DataIOFMLEmployee Emp 
  On Emp.mapJobID   = Ev.mapJobID 
  And  Emp.PartyID   = Ev.EmployeePartyID 
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl 
  ON  Rfl.ID    = Ev.ReasonForLeaveID 
  AND  Rfl.mapJobID  = @intJobID 
 INNER JOIN #TmpLeaveStatus CTLS 
  on CTLS.EventID = Ev.EventID 
  --AND CTLS.CurrentLeave = 1 
 INNER JOIN DataIOFMLLeave LV 
  ON LV.mapJobID = Emp.mapJobID 
  AND LV.EventID = Ev.EventID 
  AND LV.PeriodID = CTLS.PeriodID 
 Inner Join DataIOFMLLeaveProtectionStatus LPPS 
 On LV.mapJobId = LPPS.mapJobId 
 And LV.EventID  = LPPS.EventID 
 And LV.PeriodID = LPPS.PeriodID 
 AND LPPS.ProtectionStatusDescription = 'Approved' 
 And LV.mapErrorCode Is Null 
 INNER JOIN #TmpLeaveClassification ETLS 
  on ETLS.EventID = Ev.EventID 
  And ETLS.ClassificationID = Lv.ClassificationID 
  Left Outer Join DataIOFMLRefLeaveProtectionType LPT 
 On LPT.mapJobID = LPPS.mapJobId 
 And LPT.ProtectionTypeID = LPPS.ProtectionTypeID 
 Inner Join DataIOFMLRefLeaveClassification CL 
   On CL.mapJobId = Ev.mapJobId 
  And CL.ClassificationID = Lv.ClassificationID 
WHERE Emp.mapJobID = @intJobID 
 AND ISNULL(Emp.TaxPayerID,'') != '' 
 AND CTLS.LeaveStatus = 'Approved' 
 AND CTLS.PeriodTypeCode = 'FULL' 
 AND LPT.ShortDescription IN ('MARY KAY MIL TRN/RES') 
 AND Rfl.LongDescription not like ('%STD%') 
 --AND Not Exists (Select * From DataIOGenericFMLA FD2 
 --Where FD2.mapJobID = Ev.mapJobID 
 --AND FD2.KeyField1 = CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar) 
 --AND FD2.KeyField2 = 'LOA' 
 --AND FD2.KeyField3 != 'PEN') 
 
 
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
/****************************************************************** 
 
  FML Details Record Mapping  Military Protection  
 
Notes: If an approved leave has a protection of Military MC send an Action of LOA and reason of MCL 
  with the effective date being the begin date of the earliest approved full leave period with that coding.  -#4 
 
 If an approved leave has a protection of Mary Kay Military Leave Deployment, send an Action of LOA 
  and a reason of MIL with the effective date being the begin date of the earliest approved full leave 
  period with that coding. -#5 
*******************************************************************/ 
Set @varLogMsg = 'FML Details Record Mapping - LOA BON/MIL/MCL/PER' 
 
 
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
 Field1,						-- Employee Number (TCS)  (Field1) 
 Field2,						-- Leave Event Number   (Field2) 
 Field3,						-- Employee First Name   (Field3) 
 Field4,						-- Employee Last Name   (Field4) 
 Field5,						-- Effective Date    (Field5) 
 Field6,						-- File Action  (Field6) 
 Field7,						-- File Action Reason   (Field7) 
 Field25,						-- End Date   (Field25) 
 Field8,						-- Return to work date   (Field8) 
 Field9,						-- Return to work status  (Field9) 
 Field10,                       -- End Date      (Field 10) 
 Field50,                       -- Period Type Code    (Field50) 
 Field51 
 ) 
SELECT DISTINCT 
 @intJobID,                     -- mapJobID 
 @intJobRunLogID,               -- mapJobRunLogID 
 0,								-- mapDirectionFlag 
 @intSystemID,                  -- mapSystemID 
 @intClientID,                  -- mapClientID 
 'D',							-- mapRecordType 
 NULL,							-- mapActionCode 
 NULL,							-- mapErrorCode 
 CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar),        -- KeyField1 
 
 'LOA',													-- KeyField2 
 Case 
  WHEN LPT.ShortDescription = 'MARY KAY MIL TRN/RES' THEN 'MCL' 
  WHEN LPT.ShortDescription = 'MARY KAY MIL DEPLOY'  THEN 'MIL' 
  ELSE '' 
     END,													-- KeyField3 
 RTRIM(Emp.EmployeeID),												-- Employee Number  (Field1) 
 RIGHT('00000000' + RTRIM(Ev.EventID), 10),							-- EventID    (Field2) 
 Emp.FirstName,														-- First Name (Filed3) 
 Emp.LastName,														-- Last Name   (Filed4) 
 Convert(VARCHAR,CAST(ETLS.BeginDate AS DATETIME),112),				-- Effective Date  (Field5) 
 'LOA' ,													-- File Action   (Field6) 
 Case 
  WHEN LPT.ShortDescription = 'MARY KAY MIL TRN/RES' THEN 'MCL' 
  WHEN LPT.ShortDescription = 'MARY KAY MIL DEPLOY'  THEN 'MIL' 
  ELSE ''      END,													-- File Reason   (Field7) 
 Convert(VARCHAR,ETLS.EndDate,112),				-- End Date  (Field25) 
 Case 
 When Ev.RTWDateTypeCode in ('C','V') Then CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112) END,-- Return To Work Date (Field8) 
  Case 
 WHEN Ev.RTWDateTypeCode in ('C') THEN 'Confirmed' 
 WHEN Ev.RTWDateTypeCode in ('V') THEN 'Verified' END,				-- Return To Work Status (Field9) 
 CONVERT(VARCHAR(8),CAST(Lv.EndDate AS DATETIME),112),				-- End Date (Field10) 
 Lv.PeriodTypeCode,													-- Period Type (Field50) 
 @varLogMsg 
 
FROM DataIOFMLEvent Ev 
 INNER JOIN DataIOFMLEmployee Emp 
  On Emp.mapJobID   = Ev.mapJobID 
  And  Emp.PartyID   = Ev.EmployeePartyID 
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl 
  ON  Rfl.ID    = Ev.ReasonForLeaveID 
  AND  Rfl.mapJobID  = @intJobID 
 INNER JOIN #TmpLeaveStatus CTLS 
  on CTLS.EventID = Ev.EventID 
  --AND CTLS.CurrentLeave = 1 
 INNER JOIN DataIOFMLLeave LV 
  ON LV.mapJobID = Emp.mapJobID 
  AND LV.EventID = Ev.EventID 
  AND LV.PeriodID = CTLS.PeriodID 
 Inner Join DataIOFMLLeaveProtectionStatus LPPS 
 On LV.mapJobId = LPPS.mapJobId 
 And LV.EventID  = LPPS.EventID 
 And LV.PeriodID = LPPS.PeriodID 
 AND LPPS.ProtectionStatusDescription = 'Approved' 
 And LV.mapErrorCode Is Null 
 INNER JOIN #TmpLeaveClassification ETLS 
  on ETLS.EventID = Ev.EventID 
  And ETLS.ClassificationID = Lv.ClassificationID 
  Left Outer Join DataIOFMLRefLeaveProtectionType LPT 
 On LPT.mapJobID = LPPS.mapJobId 
 And LPT.ProtectionTypeID = LPPS.ProtectionTypeID 
 Inner Join DataIOFMLRefLeaveClassification CL 
   On CL.mapJobId = Ev.mapJobId 
  And CL.ClassificationID = Lv.ClassificationID 
WHERE Emp.mapJobID = @intJobID 
 AND ISNULL(Emp.TaxPayerID,'') != '' 
 AND CTLS.LeaveStatus = 'Approved' 
 AND CTLS.PeriodTypeCode = 'FULL' 
 --AND LPT.ShortDescription IN ('MILITARY','Mary Kay Parental 12') 
 AND LPT.ShortDescription IN ('MILITARY') 
 --AND (Rfl.ShortDescription in ('Mary Kay Military Leave Training or Reserves','Mary Kay Military Leave Deployment','NEWBORN/MOTHER'))
 AND (Rfl.ShortDescription in ('Mary Kay Military Leave Training or Reserves','Mary Kay Military Leave Deployment')) 
 AND Rfl.LongDescription not like ('%STD%') 
 AND Not Exists (Select * From DataIOGenericFMLA FD2 
 Where FD2.mapJobID = Ev.mapJobID 
 AND FD2.KeyField1 = CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar) 
 AND FD2.KeyField2 = 'LOA' 
 AND FD2.KeyField3 != 'PEN') 
 
 
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
 
 If an Approved leave has a leave reason of Newborn Mother, send an Action of PLA and a reason of BON with the effective 
 date being the begin date of the earliest approved full leave period. - #8 
 
*******************************************************************/ 
Set @varLogMsg = 'FML Details Record Mapping - PLA BON' 
 
 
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
 Field1,						-- Employee Number (TCS)  (Field1) 
 Field2,						-- Leave Event Number   (Field2) 
 Field3,						-- Employee First Name   (Field3) 
 Field4,						-- Employee Last Name   (Field4) 
 Field5,						-- Effective Date    (Field5) 
 Field6,						-- File Action     (Field6) 
 Field7,						-- File Action Reason   (Field7) 
 Field25,						-- End Date   (Field25) 
 Field8,						-- Return to work date   (Field8) 
 Field9,						-- Return to work status  (Field9) 
 Field10,                       -- End Date      (Field 10) 
 Field50,                       -- Period Type Code    (Field50) 
 Field51 
 ) 
SELECT DISTINCT 
 @intJobID,            -- mapJobID 
 @intJobRunLogID,               -- mapJobRunLogID 
 0,								-- mapDirectionFlag 
 @intSystemID,                  -- mapSystemID 
 @intClientID,                  -- mapClientID 
 'D',							-- mapRecordType 
 NULL,							-- mapActionCode 
 NULL,							-- mapErrorCode 
 CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar),        -- KeyField1 
 'PLA',																-- KeyField2 
 'BON',																-- KeyField3 
 RTRIM(Emp.EmployeeID),												-- Employee Number  (Field1) 
 RIGHT('00000000' + RTRIM(Ev.EventID), 10),							-- EventID    (Field2) 
 Emp.FirstName,														-- First Name (Filed3) 
 Emp.LastName,														-- Last Name   (Filed4) 
 Convert(VARCHAR,CAST(ETLS.BeginDate AS DATETIME),112),				-- Effective Date  (Field5) 
 'PLA',																-- File Action   (Field6) 
 'BON',                                                             -- File Reason   (Field7) 
 Convert(VARCHAR,ETLS.EndDate,112),				-- End Date  (Field25) 
 Case 
 When Ev.RTWDateTypeCode in ('C','V') Then CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112) END,-- Return To Work Date (Field8) 
  Case 
 WHEN Ev.RTWDateTypeCode in ('C') THEN 'Confirmed' 
 WHEN Ev.RTWDateTypeCode in ('V') THEN 'Verified' END,				-- Return To Work Status (Field9) 
 CONVERT(VARCHAR(8),CAST(Lv.EndDate AS DATETIME),112),				-- End Date (Field10) 
 Lv.PeriodTypeCode,													-- Period Type (Field50) 
 @varLogMsg 
 
FROM DataIOFMLEvent Ev 
 INNER JOIN DataIOFMLEmployee Emp 
  On Emp.mapJobID   = Ev.mapJobID 
  And  Emp.PartyID   = Ev.EmployeePartyID 
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl 
  ON  Rfl.ID    = Ev.ReasonForLeaveID 
 AND Rfl.mapJobID  = @intJobID 
 INNER JOIN #TmpLeaveStatus CTLS 
  on CTLS.EventID = Ev.EventID 
  --AND CTLS.CurrentLeave = 1 
 INNER JOIN DataIOFMLLeave LV 
  ON LV.mapJobID = Emp.mapJobID 
  AND LV.EventID = Ev.EventID 
  AND LV.PeriodID = CTLS.PeriodID 
 Inner Join DataIOFMLLeaveProtectionStatus LPPS 
 On LV.mapJobId = LPPS.mapJobId 
 And LV.EventID  = LPPS.EventID 
 And LV.PeriodID = LPPS.PeriodID 
 AND LPPS.ProtectionStatusDescription = 'Approved' 
 And LV.mapErrorCode Is Null 
 INNER JOIN #TmpLeaveClassification ETLS 
  on ETLS.EventID = Ev.EventID 
  And ETLS.ClassificationID = Lv.ClassificationID 
  Left Outer Join DataIOFMLRefLeaveProtectionType LPT 
 On LPT.mapJobID = LPPS.mapJobId 
 And LPT.ProtectionTypeID = LPPS.ProtectionTypeID 
 Inner Join DataIOFMLRefLeaveClassification CL 
   On CL.mapJobId = Ev.mapJobId 
  And CL.ClassificationID = Lv.ClassificationID 
WHERE Emp.mapJobID = @intJobID 
 AND ISNULL(Emp.TaxPayerID,'') != '' 
 AND CTLS.LeaveStatus = 'Approved' 
 AND CTLS.PeriodTypeCode = 'FULL' 
  And EV.EventID Not in (		
							Select LPPS.eventID
							 From DataIOFMLLeaveProtectionStatus LPPS
							  Inner Join DataIOFMLRefLeaveProtectionType LPT 
								ON LPT.mapJobID = LPPS.mapJobId 
								AND lpt.mapJobRunLogID = lpps.mapjobrunlogid 
								AND LPT.ProtectionTypeID = LPPS.ProtectionTypeID
							 Where LPPS.mapJobID = 4671 
								and lpps.protectionstatusdescription = 'approved'
								/*AND LPT.LongDescription IN ('Mary Kay Parental Leave 12 week')) */
								AND LPT.ShortDescription IN ('Mary Kay Parental 12')) 
 
  AND (Rfl.ShortDescription Like 'NEWBORN%MOTHER')
AND Not Exists (Select * From DataIOGenericFMLA FD2 
 Where FD2.mapJobID = Ev.mapJobID 
 AND FD2.KeyField1 = CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar)
 
 AND FD2.KeyField2 = 'LOA' 
 AND FD2.KeyField3 != 'PEN') 
 
 
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 

/****************************************************************** 
 
 If an Approved leave has a leave reason of Newborn Mother, send an Action of LOA and a reason of BON with the effective 
 date being the begin date of the earliest approved full leave period. - #8 
 
*******************************************************************/ 
Set @varLogMsg = 'FML Details Record Mapping - LOA BON' 
 
 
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
 Field1,						-- Employee Number (TCS)  (Field1) 
 Field2,						-- Leave Event Number   (Field2) 
 Field3,						-- Employee First Name   (Field3) 
 Field4,						-- Employee Last Name   (Field4) 
 Field5,						-- Effective Date    (Field5) 
 Field6,						-- File Action     (Field6) 
 Field7,						-- File Action Reason   (Field7) 
 Field25,						-- End Date   (Field25) 
 Field8,						-- Return to work date   (Field8) 
 Field9,						-- Return to work status  (Field9) 
 Field10,                       -- End Date      (Field 10) 
 Field50,                       -- Period Type Code    (Field50) 
 Field51 
 ) 
SELECT DISTINCT 
 @intJobID,                     -- mapJobID 
 @intJobRunLogID,               -- mapJobRunLogID 
 0,								-- mapDirectionFlag 
 @intSystemID,                  -- mapSystemID 
 @intClientID,                  -- mapClientID 
 'D',							-- mapRecordType 
 NULL,							-- mapActionCode 
 NULL,							-- mapErrorCode 
 CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar),        -- KeyField1 
 'LOA',																-- KeyField2 
 'BON',																-- KeyField3 
 RTRIM(Emp.EmployeeID),												-- Employee Number  (Field1) 
 RIGHT('00000000' + RTRIM(Ev.EventID), 10),							-- EventID    (Field2) 
 Emp.FirstName,														-- First Name (Filed3) 
 Emp.LastName,														-- Last Name   (Filed4) 
 Convert(VARCHAR,CAST(ETLS.BeginDate AS DATETIME),112),				-- Effective Date  (Field5) 
 'LOA',																-- File Action   (Field6) 
 'BON',                                                             -- File Reason   (Field7) 
 convert(varchar(8),ETLS.EndDate,112),								-- End Date (Field25)
 Case 
 When Ev.RTWDateTypeCode in ('C','V') Then CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112) END,-- Return To Work Date (Field8) 
  Case 
 WHEN Ev.RTWDateTypeCode in ('C') THEN 'Confirmed' 
 WHEN Ev.RTWDateTypeCode in ('V') THEN 'Verified' END,				-- Return To Work Status (Field9) 
 CONVERT(VARCHAR(8),CAST(Lv.EndDate AS DATETIME),112),				-- End Date (Field10) 
 Lv.PeriodTypeCode,													-- Period Type (Field50) 
 @varLogMsg 
 
FROM DataIOFMLEvent Ev 
 INNER JOIN DataIOFMLEmployee Emp 
  On Emp.mapJobID   = Ev.mapJobID 
  And  Emp.PartyID   = Ev.EmployeePartyID 
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl 
  ON  Rfl.ID    = Ev.ReasonForLeaveID 
  AND  Rfl.mapJobID  = @intJobID 
 INNER JOIN #TmpLeaveStatus CTLS 
  on CTLS.EventID = Ev.EventID 
  --AND CTLS.CurrentLeave = 1 
 INNER JOIN DataIOFMLLeave LV 
  ON LV.mapJobID = Emp.mapJobID 
  AND LV.EventID = Ev.EventID 
  AND LV.PeriodID = CTLS.PeriodID 
 Inner Join DataIOFMLLeaveProtectionStatus LPPS 
 On LV.mapJobId = LPPS.mapJobId 
 And LV.EventID  = LPPS.EventID 
 And LV.PeriodID = LPPS.PeriodID 
 AND LPPS.ProtectionStatusDescription = 'Approved' 
 And LV.mapErrorCode Is Null 
 INNER JOIN #TmpLeaveClassification ETLS 
  on ETLS.EventID = Ev.EventID 
  And ETLS.ClassificationID = Lv.ClassificationID 
  Left Outer Join DataIOFMLRefLeaveProtectionType LPT 
 On LPT.mapJobID = LPPS.mapJobId 
 And LPT.ProtectionTypeID = LPPS.ProtectionTypeID 
 Inner Join DataIOFMLRefLeaveClassification CL 
   On CL.mapJobId = Ev.mapJobId 
  And CL.ClassificationID = Lv.ClassificationID 
WHERE Emp.mapJobID = @intJobID 
 AND ISNULL(Emp.TaxPayerID,'') != '' 
 AND CTLS.LeaveStatus = 'Approved' 
 AND CTLS.PeriodTypeCode = 'FULL' 
 --AND LPT.ShortDescription IN ('FMLA') 
 /*AND LPT.LongDescription IN ('Mary Kay Parental Leave 12 week') */
 AND LPT.ShortDescription IN ('Mary Kay Parental 12') 
 AND (Rfl.ShortDescription Like 'NEWBORN%MOTHER')
 AND Rfl.LongDescription not like ('%STD%') 
 AND Not Exists (Select * From DataIOGenericFMLA FD2 
 Where FD2.mapJobID = Ev.mapJobID 
 AND FD2.KeyField1 = CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar) 
 AND FD2.KeyField2 = 'LOA' 
 AND FD2.KeyField3 != 'PEN') 
 
 
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/****************************************************************** 
 
FML Details Record Mapping  LOA PER   - #9 
 
Notes: If an approved leave has a classification of Corporate and a leave reason of Mary Kay Personal, then send an Action 
of LOA and a Reason of PER with the effective date being the begin date of the earliest approved full leave period with that coding. 
 
  If an approved leave has a classification of Corporate and a protection of Mary Kay Corporate Medical Leave, send an Action of LOA 
  and a reason of MED with the effective date being the begin date of the earliest approved full leave period.  - #14 
 
 
*******************************************************************/ 
Set @varLogMsg = 'FML Details Record Mapping - LOA BON/MIL/MCL/PER' 
 
 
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
 Field1,                         -- Employee Number (TCS)  (Field1) 
 Field2,                         -- Leave Event Number   (Field2) 
 Field3,                         -- Employee First Name   (Field3) 
 Field4,                         -- Employee Last Name   (Field4) 
 Field5,                         -- Effective Date (Field5) 
Field6,                         -- File Action     (Field6) 
 Field7,                         -- File Action Reason   (Field7) 
 Field25,						-- End Date   (Field25) 
 Field8,                         -- Return to work date   (Field8) 
 Field9,                         -- Return to work status  (Field9) 
 Field10,                        -- End Date      (Field 10) 
 Field50,                        -- Period Type Code    (Field50) 
 Field51 
 ) 
SELECT DISTINCT 
 @intJobID,                      -- mapJobID 
 @intJobRunLogID,                -- mapJobRunLogID 
 0,								 -- mapDirectionFlag
 @intSystemID,                   -- mapSystemID 
 @intClientID, -- mapClientID 
 'D',                            -- mapRecordType 
 NULL,                           -- mapActionCode 
 NULL,                           -- mapErrorCode 
 CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar),            -- KeyField1 
 'LOA',								-- KeyField2 
 'PER',								-- KeyField3 
 RTRIM(Emp.EmployeeID),								-- Employee Number  (Field1) 
 RIGHT('00000000' + RTRIM(Ev.EventID), 10),         -- EventID    (Field2) 
 Emp.FirstName,										-- First Name (Filed3) 
 Emp.LastName,										-- Last Name   (Filed4) 
 Convert(VARCHAR,CAST(ETLS.BeginDate AS DATETIME),112),              -- Effective Date  (Field5) 
 'LOA',												-- File Action   (Field6) 
 'PER',												-- File Reason   (Field7) 
 Convert(VARCHAR,ETLS.EndDate,112),				-- End Date  (Field25) 
 Case 
 When Ev.RTWDateTypeCode in ('C','V') Then CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112) END,  -- Return To Work Date (Field8) 
  Case 
 WHEN Ev.RTWDateTypeCode in ('C') THEN 'Confirmed' 
 WHEN Ev.RTWDateTypeCode in ('V') THEN 'Verified' END,   -- Return To Work Status (Field9) 
 CONVERT(VARCHAR(8),CAST(Lv.EndDate AS DATETIME),112),   -- End Date (Field10) 
 Lv.PeriodTypeCode,										 -- Period Type (Field50) 
 @varLogMsg 
 
FROM DataIOFMLEvent Ev 
 INNER JOIN DataIOFMLEmployee Emp 
  On Emp.mapJobID   = Ev.mapJobID 
  And  Emp.PartyID   = Ev.EmployeePartyID 
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl 
  ON  Rfl.ID    = Ev.ReasonForLeaveID 
  AND  Rfl.mapJobID  = @intJobID 
 INNER JOIN #TmpLeaveStatus CTLS 
  on CTLS.EventID = Ev.EventID 
  --AND CTLS.CurrentLeave = 1 
 INNER JOIN DataIOFMLLeave LV 
  ON LV.mapJobID = Emp.mapJobID 
  AND LV.EventID = Ev.EventID 
  AND LV.PeriodID = CTLS.PeriodID 
 Inner Join DataIOFMLLeaveProtectionStatus LPPS 
 On LV.mapJobId = LPPS.mapJobId 
 And LV.EventID  = LPPS.EventID 
 And LV.PeriodID = LPPS.PeriodID 
 AND LPPS.ProtectionStatusDescription = 'Approved' 
 And LV.mapErrorCode Is Null 
 INNER JOIN #TmpLeaveClassification ETLS 
  on ETLS.EventID = Ev.EventID 
  And ETLS.ClassificationID = Lv.ClassificationID 
  Left Outer Join DataIOFMLRefLeaveProtectionType LPT 
 On LPT.mapJobID = LPPS.mapJobId 
 And LPT.ProtectionTypeID = LPPS.ProtectionTypeID 
 Inner Join DataIOFMLRefLeaveClassification CL 
   On CL.mapJobId = Ev.mapJobId 
   And CL.ClassificationID = Lv.ClassificationID 
 
WHERE Emp.mapJobID = @intJobID 
 AND ISNULL(Emp.TaxPayerID,'') != '' 
 AND CTLS.LeaveStatus = 'Approved' 
 AND CTLS.PeriodTypeCode = 'FULL' 
 AND LPT.ShortDescription Not IN ('FMLA','MILITARY') 
 AND CL.LongDescription in  ('Corporate') 
 AND LPT.ShortDescription in ('Mary Kay Personal') 
 AND Not Exists (Select * From DataIOGenericFMLA FD2 
 Where FD2.mapJobID = Ev.mapJobID 
 AND FD2.KeyField1 = CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar) 
 AND FD2.KeyField2 = 'LOA' 
 AND FD2.KeyField3 != 'PEN') 
 
 
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 





 
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
/****************************************************************** 
  FML Details Record Mapping  PLA APD/APF  #6/#7 
 
Notes: If an approved full leave period has approved protection of Mary Kay Parental Leave and any other protection EXCEPT for FMLA, 
 send action of PLA and reason of APD with effective date being the earliest date of the approved period begin date. 
*******************************************************************/ 
 
Set @varLogMsg = 'PLA and ADP/APF - Mary Kay Parental Leave any other protection EXCEPT for FMLA/With FMLA' 
 
 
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
 Field1,                         -- Employee Number (TCS)  (Field1) 
 Field2,                         -- Leave Event Number   (Field2) 
 Field3,                         -- Employee First Name   (Field3) 
 Field4,        -- Employee Last Name   (Field4) 
 Field5,                         -- Effective Date    (Field5) 
 Field6,                         -- File Action     (Field6) 
 Field7,                         -- File Action Reason   (Field7) 
 Field25,						-- End Date   (Field25) 
 Field8,                         -- Return to work date   (Field8) 
 Field9,						 -- Return to work status  (Field9) 
 Field10,                        -- End Date      (Field 10) 
 Field50  -- Period Type Code    (Field50) 
 ) 
SELECT DISTINCT 
 @intJobID,                      -- mapJobID 
 @intJobRunLogID,                -- mapJobRunLogID 
 0,                              -- mapDirectionFlag 
 @intSystemID,                   -- mapSystemID 
 @intClientID,             -- mapClientID 
 'D', -- mapRecordType 
 NULL,                           -- mapActionCode 
 NULL,							 -- mapErrorCode 
 CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar),           -- KeyField1 
'PLA',															       -- KeyField2 
 CASE 
 WHEN CL.LongDescription like ('%FMLA%') THEN 'APF' 
 ELSE 'APD' END,														-- KeyField3 
 RTRIM(Emp.EmployeeID),									-- Employee Number  (Field1) 
 RIGHT('00000000' + RTRIM(Ev.EventID), 10),				-- EventID    (Field2) 
 Emp.FirstName,											-- First Name   (Filed3) 
 Emp.LastName,											-- Last Name (Filed4) 
 Convert(VARCHAR,CAST(ETLS.BeginDate AS DATETIME),112), -- Effective Date  (Field5) 
 'PLA',													-- File Action   (Field6) 
 CASE 
 WHEN CL.LongDescription like ('%FMLA%') THEN 'APF' 
 ELSE 'APD' END,										-- File Reason   (Field7) 
 Convert(VARCHAR,ETLS.EndDate,112),				-- End Date  (Field25) 
 CASE 
 When Ev.RTWDateTypeCode in ('C','V') Then CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112) END,-- Return To Work Date (Field8) 
  CASE 
 WHEN Ev.RTWDateTypeCode in ('C') THEN 'Confirmed' 
 WHEN Ev.RTWDateTypeCode in ('V') THEN 'Verified' END,    -- Return To Work Status (Field9) 
 CONVERT(VARCHAR(8),CAST(ETLS.BeginDate AS DATETIME),112),-- End Date (Field10) 
 Lv.PeriodTypeCode										  -- Period Type (Field50) 
 
FROM DataIOFMLEvent Ev 
 INNER JOIN DataIOFMLEmployee Emp 
  On Emp.mapJobID   = Ev.mapJobID 
  And  Emp.PartyID   = Ev.EmployeePartyID 
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl 
  ON  Rfl.ID    = Ev.ReasonForLeaveID 
  AND  Rfl.mapJobID  = @intJobID 
 INNER JOIN #TmpLeaveStatus CTLS 
  on CTLS.EventID = Ev.EventID 
  --AND CTLS.CurrentLeave = 1 
 INNER JOIN DataIOFMLLeave LV 
  ON LV.mapJobID = Emp.mapJobID 
  AND LV.EventID = Ev.EventID 
  AND LV.PeriodID = CTLS.PeriodID 
 INNER JOIN #TmpLeaveClassification ETLS 
  on ETLS.EventID = Ev.EventID 
  And ETLS.ClassificationID = Lv.ClassificationID 
 Inner Join DataIOFMLLeaveProtectionStatus LPPS 
 On LV.mapJobId = LPPS.mapJobId 
 And LV.EventID  = LPPS.EventID 
 And LV.PeriodID = LPPS.PeriodID 
 AND LPPS.ProtectionStatusDescription = 'Approved' 
 And LV.mapErrorCode Is Null 
Left Outer Join DataIOFMLRefLeaveProtectionType LPT 
 On LPT.mapJobID = LPPS.mapJobId 
And LPT.ProtectionTypeID = LPPS.ProtectionTypeID 
Inner Join DataIOFMLRefLeaveClassification CL 
   On CL.mapJobId = Ev.mapJobId 
   And CL.ClassificationID = Lv.ClassificationID 
 
WHERE Emp.mapJobID = @intJobID 
 AND ISNULL(Emp.TaxPayerID,'') != '' 
 AND CTLS.LeaveStatus = 'Approved' 
 AND CTLS.PeriodTypeCode = 'FULL' 
 /*AND LPT.LongDescription like ('%Mary Kay Parental Leave%') */
 AND LPT.ShortDescription like ('%Mary Kay Parental%') 
 AND Not Exists (Select * From DataIOGenericFMLA FD2 
 Where FD2.mapJobID = Ev.mapJobID 
 AND FD2.KeyField1 = CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar) 
 AND FD2.KeyField2 = 'LOA' 
 AND FD2.KeyField3 != 'PEN') 
 
 
 
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
 
 
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
Notes: 10. If a full leave period is approved for STD only and any other protection or classification is denied, 
send an Action of STD and a Reason of STD with the effective 
date the begin date of the earliest approved full period with that coding. 
*******************************************************************/ 
 
Set @varLogMsg = 'Classification of STD - STD/STD' 
 
 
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
 Field1,						 -- Employee Number (TCS)  (Field1) 
 Field2,                         -- Leave Event Number   (Field2) 
 Field3,                         -- Employee First Name   (Field3) 
 Field4,                         -- Employee Last Name   (Field4) 
 Field5,                         -- Effective Date    (Field5) 
 Field6,                         -- File Action    (Field6) 
 Field7,                         -- File Action Reason   (Field7) 
 Field25,						-- End Date   (Field25) 
 Field8,                         -- Return to work date   (Field8) 
 Field9
 
 ,Field30
 ,Field31
 ,Field32
   
 ) 
SELECT DISTINCT 
 @intJobID,										-- mapJobID 
 @intJobRunLogID,								-- mapJobRunLogID 
 0,												-- mapDirectionFlag 
 @intSystemID,									-- mapSystemID 
 @intClientID,									-- mapClientID 
 'D',											-- mapRecordType 
 NULL,											-- mapActionCode 
 NULL,											-- mapErrorCode 
 CAST(SBD.EventID as Varchar),					-- KeyField1 
 'STD',											-- KeyField2 
 'STD',											-- KeyField3 
 RTRIM(EMP.EmployeeID) AS Subscriber,			-- Employee Number  (Field1) 
 RIGHT('00000000' + RTRIM(SBD.EventID), 10),	-- EventID    (Field2) 
 ME.NameFirst,									-- First Name   (Filed3) 
 ME.NameLast,									-- Last Name   (Filed4) 
 Convert(VarChar(8),Cast(SBD.BeginDate AS DATETIME),112),-- Effective Date  (Field5) 
 'STD',											-- File Action 
 'STD',											-- File Reason 
 Convert(VARCHAR,SBD.EndDate,112),				-- End Date  (Field25) 
 CASE 
 When FML.RTWDateTypeCode in ('C','V') Then Convert(VarChar(8),Cast(FML.RTWDate AS DATETIME),112) END, 
 CASE 
 WHEN FML.RTWDateTypeCode in ('C') THEN 'Confirmed' 
 WHEN FML.RTWDateTypeCode in ('V') THEN 'Verified' END 

 /* Tracking Changes */
 ,Convert(VARCHAR,SBD.EndDate,112)				 
 ,CASE 
 When FML.RTWDateTypeCode in ('C','V') Then Convert(VarChar(8),Cast(FML.RTWDate AS DATETIME),112) END
 ,CASE 
 WHEN FML.RTWDateTypeCode in ('C') THEN 'Confirmed' 
 WHEN FML.RTWDateTypeCode in ('V') THEN 'Verified' END 

From DataIOClaim C 
 Inner Join DataIOClaimantInfo CLI 
  On CLI.SubscriberID = C.SubscriberID 
   And CLI.ClaimID = C.ClaimID 
   And CLI.mapJobID = C.mapJobID 
 Inner Join DataIOClaimStatus CS 
  On CS.ClaimId = C.ClaimId 
   And CS.mapJobId = C.mapJobID 
   And Convert(VarChar, CS.BeginRowDate,112)<= @dteRunDate 
   And Convert(VarChar, CS.EndRowDate,112)>= @dteRunDate 
 Inner Join DataIOMember ME 
  On C.SubscriberID = ME.SubscriberID 
      And C.mapJobID = ME.mapJobID 
 Inner Join DataIOFMLEmployee Emp 
  On Emp.mapJobID = CLI.mapJobID 
   And EMP.TaxPayerID = Replace (Me.SSN,'-','') 
 --Inner Join DataIOFMLRefLeaveClassification CL 
 -- On CL.mapJobId = C.mapJobID 
  --And CL.ClassificationID = Lv.ClassificationID 
 Inner Join DataIOSTDClaimCoverage STD 
  On C.ClaimID = STD.ClaimID 
   And C.mapJobID = STD.mapJobID 
 Inner Join #TmpSTDBeginDate SBD 
ON SBD.ClaimID = STD.ClaimID 
   and SBD.FirstDate = 1 
 Inner Join DataIOFMLEventSTDClaim FMST 
 on FMST.ClaimID = C.ClaimID 
	and C.mapJobID = FMST.mapJobID
	and SBD.EventID = FMST.EventID -- lsh 3/25/2020
 Inner join DataIOFMLEvent FML 
 On FMST.EventID = FML.EventID 
	and FMST.mapJobID = FML.mapJobID
-- lsh 8/30/19
	inner join DataIOFMLLeave L
		on FML.mapJobID = l.mapJobID
			and fml.EventID = l.EventID

Left Join (Select Distinct mapjobid, ClaimId, ClaimStatusTypeCode From  DataIOClaimStatus where mapjobid = @intJobID) CS1
	On    CS1.mapjobid = C.mapJobId
	And   CS1.ClaimId = C.ClaimId
	And   CS1.ClaimStatusTypeCode     = 'PAYINP'

Left Join (Select Distinct mapjobid, ClaimId, ClaimStatusTypeCode From  DataIOClaimStatus where mapjobid = @intJobID) CS2
	On    CS2.mapjobid = C.mapJobId
	And   CS2.ClaimId = C.ClaimId
	And   CS2.ClaimStatusTypeCode     = 'MUERR'

WHERE C.mapJobID = @intJobID 
 And C.AdminAreaCode In ('SIS','STD') 
 -- AND (ClaimStatusEventCode = 'OP' or ClaimStatusTypeCode = 'PAYINP') --added PAYINP 
 and CS1.ClaimId is not null				/* Approved			*/
 and CS2.ClaimId is null					/* Remove MU_ERROR	*/
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
/****************************************************************** 
 
11. If a full leave period is approved for both FMLA and STD, send an Action of STD and a reason of STF with the 
effective date the begin date of the earliest approved full 
leave period with that coding. 
*******************************************************************/ 
 
Set @varLogMsg = 'Classification of STD only/STD and FMLA ' 
 
 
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
 Field1,							-- Employee Number (TCS)  (Field1) 
 Field2,							-- Leave Event Number   (Field2) 
 Field3,							-- Employee First Name   (Field3) 
 Field4,							-- Employee Last Name   (Field4) 
 Field5,							-- Effective Date    (Field5) 
 Field6,							-- File Action     (Field6) 
 Field7,							-- File Action Reason   (Field7) 
 Field25,						-- End Date   (Field25) 
 Field8,							-- Return to work date   (Field8) 
 Field9,                            -- Return to work status  (Field9) 
 Field10,                           -- End Date      (Field 10) 
 Field50							-- Period Type Code    (Field50) 
 ) 
SELECT DISTINCT 
 @intJobID,										-- mapJobID 
 @intJobRunLogID,								-- mapJobRunLogID 
 0,												-- mapDirectionFlag 
 @intSystemID,									-- mapSystemID 
 @intClientID,									-- mapClientID 
 'D',											-- mapRecordType 
 NULL,											-- mapActionCode 
 NULL,											-- mapErrorCode 
 CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar),       -- KeyField1 
 'STD',     -- KeyField2 
 'STF',											-- KeyField3 
 RTRIM(Emp.EmployeeID),                         -- Employee Number  (Field1) 
 RIGHT('00000000' + RTRIM(Ev.EventID), 10),     -- EventID    (Field2) 
 Emp.FirstName,                                 -- First Name   (Filed3) 
 Emp.LastName,									-- Last Name   (Filed4) 
 Convert(VARCHAR,CAST(ETLS.BeginDate AS DATETIME),112),               -- Effective Date  (Field5) 
 'STD',											-- File Action 
 'STF',											-- File Reason 
 Convert(VARCHAR,ETLS.EndDate,112),				-- End Date  (Field25) 
 Case 
 When Ev.RTWDateTypeCode in ('C','V') Then CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112) END,-- Return To Work Date (Field8) 
  Case 
 WHEN Ev.RTWDateTypeCode in ('C') THEN 'Confirmed' 
 WHEN Ev.RTWDateTypeCode in ('V') THEN 'Verified' END,              -- Return To Work Status (Field9) 
 CONVERT(VARCHAR(8),CAST(ETLS.BeginDate AS DATETIME),112),          -- End Date (Field10) 
 Lv.PeriodTypeCode													-- Period Type (Field50) 
 
 
FROM DataIOFMLEvent Ev 
 INNER JOIN DataIOFMLEmployee Emp 
  On Emp.mapJobID   = Ev.mapJobID 
  And  Emp.PartyID = Ev.EmployeePartyID 
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl 
  ON  Rfl.ID    = Ev.ReasonForLeaveID 
  AND  Rfl.mapJobID  = @intJobID 
 INNER JOIN #TmpLeaveStatus CTLS 
  on CTLS.EventID = Ev.EventID 
  --AND CTLS.CurrentLeave = 1 
 INNER JOIN DataIOFMLLeave LV 
  ON LV.mapJobID = Emp.mapJobID 
  AND LV.EventID = Ev.EventID 
  AND LV.PeriodID = CTLS.PeriodID 
 INNER JOIN #TmpLeaveClassification ETLS 
  on ETLS.EventID = Ev.EventID 
  And ETLS.ClassificationID = Lv.ClassificationID 
 Inner Join DataIOFMLLeaveProtectionStatus LPPS 
 On LV.mapJobId = LPPS.mapJobId 
 And LV.EventID  = LPPS.EventID 
 And LV.PeriodID = LPPS.PeriodID 
 AND LPPS.ProtectionStatusDescription like 'Approved%' 
 And LV.mapErrorCode Is Null 
Left Outer Join DataIOFMLRefLeaveProtectionType LPT 
 On LPT.mapJobID = LPPS.mapJobId 
 And LPT.ProtectionTypeID = LPPS.ProtectionTypeID 
Inner Join DataIOFMLRefLeaveClassification CL 
   On CL.mapJobId = Ev.mapJobId 
   And CL.ClassificationID = Lv.ClassificationID 
WHERE Emp.mapJobID = @intJobID 
 AND ISNULL(Emp.TaxPayerID,'') != '' 
 AND CTLS.LeaveStatus = 'Approved' 
 AND CTLS.PeriodTypeCode = 'FULL' 
 AND CL.LongDescription like ('STD/FMLA%') 
 
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
Notes: If a full leave period is approved for both FMLA and WC, send an Action of LOA and a reason of WCF along with any other classification 
with the effective date the begin date of the earliest approved full leave period with that coding.  - #12 
 
*******************************************************************/ 
 
Set @varLogMsg = 'Classification of FML and WC - LOA/WCF' 
 
 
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
 Field1,							-- Employee Number (TCS)  (Field1) 
 Field2,							-- Leave Event Number   (Field2) 
 Field3,							-- Employee First Name   (Field3) 
 Field4,							-- Employee Last Name   (Field4) 
 Field5,							-- Effective Date (Field5) 
 Field6,							-- File Action     (Field6) 
 Field7,							-- File Action Reason   (Field7) 
Field25,						-- End Date   (Field25) 
  Field8,							-- Return to work date   (Field8) 
 Field9,                            -- Return to work status  (Field9) 
 Field10,    -- End Date      (Field 10) 
 Field50							-- Period Type Code    (Field50) 
 ) 
SELECT DISTINCT 
 @intJobID,                         -- mapJobID 
 @intJobRunLogID,     -- mapJobRunLogID 
 0,                                 -- mapDirectionFlag 
 @intSystemID,                      -- mapSystemID 
 @intClientID,                      -- mapClientID 
 'D',                               -- mapRecordType 
 NULL,                              -- mapActionCode 
 NULL,								-- mapErrorCode 
 CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar), -- KeyField1 
 'LOA',                                    -- KeyField2 
 'WCF',                                    -- KeyField3 
 RTRIM(Emp.EmployeeID),                    -- Employee Number  (Field1) 
 RIGHT('00000000' + RTRIM(Ev.EventID), 10),-- EventID    (Field2) 
 Emp.FirstName,                            -- First Name   (Filed3) 
 Emp.LastName,                             -- Last Name   (Filed4) 
 Convert(VARCHAR,CAST(ETLS.BeginDate AS DATETIME),112),-- Effective Date  (Field5) 
 'LOA',                                    -- File Action   (Field6) 
 'WCF',                                    -- File Reason   (Field7) 
 Convert(VARCHAR,ETLS.EndDate,112),				-- End Date  (Field25) 
 Case 
 When Ev.RTWDateTypeCode in ('C','V') Then CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112) END,-- Return To Work Date (Field8) 
  Case 
 WHEN Ev.RTWDateTypeCode in ('C') THEN 'Confirmed' 
 WHEN Ev.RTWDateTypeCode in ('V') THEN 'Verified' END,					-- Return To Work Status (Field9) 
 CONVERT(VARCHAR(8),CAST(ETLS.BeginDate AS DATETIME),112),              -- End Date (Field10) 
 Lv.PeriodTypeCode														-- Period Type (Field50) 
 
FROM DataIOFMLEvent Ev 
 INNER JOIN DataIOFMLEmployee Emp 
  On Emp.mapJobID   = Ev.mapJobID 
  And  Emp.PartyID   = Ev.EmployeePartyID 
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl 
  ON  Rfl.ID   = Ev.ReasonForLeaveID 
  AND  Rfl.mapJobID  = @intJobID 
 INNER JOIN #TmpLeaveStatus CTLS 
  on CTLS.EventID = Ev.EventID 
  --AND CTLS.CurrentLeave = 1 
 INNER JOIN DataIOFMLLeave LV 
  ON LV.mapJobID = Emp.mapJobID 
  AND LV.EventID = Ev.EventID 
  AND LV.PeriodID = CTLS.PeriodID 
 INNER JOIN #TmpLeaveClassification ETLS 
  on ETLS.EventID = Ev.EventID 
  And ETLS.ClassificationID = Lv.ClassificationID 
 Inner Join DataIOFMLLeaveProtectionStatus LPPS 
 On LV.mapJobId = LPPS.mapJobId 
 And LV.EventID  = LPPS.EventID 
 And LV.PeriodID = LPPS.PeriodID 
 AND LPPS.ProtectionStatusDescription = 'Approved' 
 And LV.mapErrorCode Is Null 
Left Outer Join DataIOFMLRefLeaveProtectionType LPT 
 On LPT.mapJobID = LPPS.mapJobId 
 And LPT.ProtectionTypeID = LPPS.ProtectionTypeID 
Inner Join DataIOFMLRefLeaveClassification CL 
   On CL.mapJobId = Ev.mapJobId 
   And CL.ClassificationID = Lv.ClassificationID 
WHERE Emp.mapJobID = @intJobID 
 AND ISNULL(Emp.TaxPayerID,'') != '' 
 AND CTLS.LeaveStatus = 'Approved' 
 AND CTLS.PeriodTypeCode = 'FULL' 
  And CL.LongDescription like ('%WC%FMLA%') 
 AND Not Exists (Select * From DataIOGenericFMLA FD2 
 Where FD2.mapJobID = Ev.mapJobID 
 AND FD2.KeyField1 = CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar) 
 AND FD2.KeyField2 = 'LOA' 
 AND FD2.KeyField3 != 'PEN') 
 
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
Notes: 13. If a full leave period is approved for a Leave reason of EE Health and a protection of FMLA only. send an 
Action code of LOA with a reason code of MDF with the effective date the begin date of the earliest full leave period with that coding. 
 
*******************************************************************/ 
 
Set @varLogMsg = 'Classification of FML AND HAS a leave reason of EE Health - LOA/MDF' 
 
 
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
 Field1,                         -- Employee Number (TCS)  (Field1) 
 Field2,                         -- Leave Event Number   (Field2) 
 Field3,                         -- Employee First Name   (Field3) 
 Field4,                         -- Employee Last Name   (Field4) 
 Field5,                         -- Effective Date    (Field5) 
 Field6,                         -- File Action     (Field6) 
 Field7,                         -- File Action Reason   (Field7) 
Field25,						-- End Date   (Field25) 
  Field8,                         -- Return to work date   (Field8) 
 Field9,                         -- Return to work status  (Field9) 
 Field10,                        -- End Date      (Field 10) 
 Field50                         -- Period Type Code    (Field50) 
 ) 
SELECT DISTINCT 
 @intJobID,                         -- mapJobID 
 @intJobRunLogID,                   -- mapJobRunLogID 
 0,                                 -- mapDirectionFlag 
 @intSystemID,                      -- mapSystemID 
 @intClientID,                      -- mapClientID 
 'D',								-- mapRecordType 
 NULL,                              -- mapActionCode 
 NULL,                              -- mapErrorCode 
 CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar),-- KeyField1 
 'LOA',								-- KeyField2 
 'MDF',								-- KeyField3 
 RTRIM(Emp.EmployeeID),             -- Employee Number  (Field1) 
 RIGHT('00000000' + RTRIM(Ev.EventID), 10),-- EventID    (Field2) 
 Emp.FirstName,                     -- First Name   (Filed3) 
 Emp.LastName,                      -- Last Name   (Filed4) 
 Convert(VARCHAR,CAST(ETLS.BeginDate AS DATETIME),112),-- Effective Date  (Field5) 
'LOA',                      -- File Action   (Field6) 
 'MDF',                             -- File Reason   (Field7) 
 Convert(VARCHAR,ETLS.EndDate,112),				-- End Date  (Field25) 
 Case 
 When Ev.RTWDateTypeCode in ('C','V') Then CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112) END,-- Return To Work Date (Field8) 
  Case 
 WHEN Ev.RTWDateTypeCode in ('C') THEN 'Confirmed' 
 WHEN Ev.RTWDateTypeCode in ('V') THEN 'Verified' END,              -- Return To Work Status (Field9) 
 CONVERT(VARCHAR(8),CAST(ETLS.BeginDate AS DATETIME),112),          -- End Date (Field10) 
 Lv.PeriodTypeCode													-- Period Type (Field50) 
 
FROM DataIOFMLEvent Ev 
 INNER JOIN DataIOFMLEmployee Emp 
  On Emp.mapJobID   = Ev.mapJobID 
  And  Emp.PartyID   = Ev.EmployeePartyID 
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl 
  ON  Rfl.ID    = Ev.ReasonForLeaveID 
  AND  Rfl.mapJobID  = @intJobID 
 INNER JOIN #TmpLeaveStatus CTLS 
  on CTLS.EventID = Ev.EventID 
  --AND CTLS.CurrentLeave = 1 -- changed for 
 INNER JOIN DataIOFMLLeave LV 
  ON LV.mapJobID = Emp.mapJobID 
  AND LV.EventID = Ev.EventID 
  AND LV.PeriodID = CTLS.PeriodID 
 INNER JOIN #TmpLeaveClassification ETLS 
  on ETLS.EventID = Ev.EventID 
  And ETLS.ClassificationID = Lv.ClassificationID 
 Inner Join DataIOFMLLeaveProtectionStatus LPPS 
 On LV.mapJobId = LPPS.mapJobId 
 And LV.EventID  = LPPS.EventID 
 And LV.PeriodID = LPPS.PeriodID 
 AND LPPS.ProtectionStatusDescription = 'Approved' 
 And LV.mapErrorCode Is Null 
Left Outer Join DataIOFMLRefLeaveProtectionType LPT 
 On LPT.mapJobID = LPPS.mapJobId 
 And LPT.ProtectionTypeID = LPPS.ProtectionTypeID 
Inner Join DataIOFMLRefLeaveClassification CL 
On CL.mapJobId = Ev.mapJobId 
   And CL.ClassificationID = Lv.ClassificationID 
WHERE Emp.mapJobID = @intJobID 
 AND ISNULL(Emp.TaxPayerID,'') != '' 
AND CTLS.LeaveStatus = 'Approved' 
 AND CTLS.PeriodTypeCode = 'FULL' 
 AND Rfl.ShortDescription in ('EE Health') 
 AND (CL.LongDescription like 'FMLA%')-- or LPT.ShortDescription = 'FMLA') 
 AND Not Exists (Select * From DataIOGenericFMLA FD2 
 Where FD2.mapJobID = Ev.mapJobID 
 AND FD2.KeyField1 = CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar) 
 AND FD2.KeyField2 = 'LOA' 
 AND FD2.KeyField3 != 'PEN') 
 
 
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
Notes: 14. If an approved leave has a classification of Corporate and a protection of Mary Kay Corporate Medical Leave, 
  send an Action of LOA and a reason of MED with the effective date being the begin date of the earliest approved full leave period. 
*******************************************************************/ 
 
Set @varLogMsg = 'Classification of FML AND HAS a leave reason of EE Health - LOA/MED' 
 
 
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
 Field1,							-- Employee Number (TCS)  (Field1) 
 Field2,							-- Leave Event Number   (Field2) 
 Field3,							-- Employee First Name   (Field3) 
 Field4,							-- Employee Last Name   (Field4) 
 Field5,							-- Effective Date    (Field5) 
 Field6,							-- File Action     (Field6) 
 Field7,							-- File Action Reason   (Field7) 
Field25,						-- End Date   (Field25) 
  Field8,							-- Return to work date   (Field8) 
 Field9,                            -- Return to work status  (Field9) 
 Field10,							-- End Date  (Field 10) 
 Field50							-- Period Type Code    (Field50) 
 ) 
SELECT DISTINCT 
 @intJobID,                         -- mapJobID 
 @intJobRunLogID,                   -- mapJobRunLogID 
 0,                                 -- mapDirectionFlag 
 @intSystemID,               -- mapSystemID 
 @intClientID,                      -- mapClientID 
  'D',								-- mapRecordType 
 NULL,                                     -- mapActionCode 
 NULL,                                     -- mapErrorCode 
 CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar),          -- KeyField1 
 'LOA',										-- KeyField2 
 'MED',										-- KeyField3 
 RTRIM(Emp.EmployeeID),                     -- Employee Number  (Field1) 
 RIGHT('00000000' + RTRIM(Ev.EventID), 10), -- EventID    (Field2) 
 Emp.FirstName,                             -- First Name   (Filed3) 
 
 Emp.LastName,                              -- Last Name   (Filed4) 
 Convert(VARCHAR,CAST(ETLS.BeginDate AS DATETIME),112), -- Effective Date  (Field5) 
 'LOA',										-- File Action   (Field6) 
 'MED',										-- File Reason   (Field7) 
 Convert(VARCHAR,ETLS.EndDate,112),				-- End Date  (Field25) 
 Case 
 When Ev.RTWDateTypeCode in ('C','V') Then CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112) END,-- Return To Work Date (Field8) 
  Case 
 WHEN Ev.RTWDateTypeCode in ('C') THEN 'Confirmed' 
 WHEN Ev.RTWDateTypeCode in ('V') THEN 'Verified' END,					-- Return To Work Status (Field9) 
 CONVERT(VARCHAR(8),CAST(ETLS.BeginDate AS DATETIME),112),              -- End Date (Field10) 
 Lv.PeriodTypeCode														-- Period Type (Field50) 
 
FROM DataIOFMLEvent Ev 
 INNER JOIN DataIOFMLEmployee Emp 
  On Emp.mapJobID   = Ev.mapJobID 
  And  Emp.PartyID   = Ev.EmployeePartyID 
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl 
  ON  Rfl.ID    = Ev.ReasonForLeaveID 
  AND  Rfl.mapJobID  = @intJobID 
 INNER JOIN #TmpLeaveStatus CTLS 
on CTLS.EventID = Ev.EventID 
--AND CTLS.CurrentLeave = 1 -- changed for 
 INNER JOIN DataIOFMLLeave LV 
  ON LV.mapJobID = Emp.mapJobID 
  AND LV.EventID = Ev.EventID 
  AND LV.PeriodID = CTLS.PeriodID 
 INNER JOIN #TmpLeaveClassification ETLS 
  on ETLS.EventID = Ev.EventID 
  And ETLS.ClassificationID = Lv.ClassificationID 
 Inner Join DataIOFMLLeaveProtectionStatus LPPS 
 On LV.mapJobId = LPPS.mapJobId 
 And LV.EventID  = LPPS.EventID 
 And LV.PeriodID = LPPS.PeriodID 
 AND LPPS.ProtectionStatusDescription = 'Approved' 
 And LV.mapErrorCode Is Null 
Left Outer Join DataIOFMLRefLeaveProtectionType LPT 
 On LPT.mapJobID = LPPS.mapJobId 
 And LPT.ProtectionTypeID = LPPS.ProtectionTypeID 
Inner Join DataIOFMLRefLeaveClassification CL 
   On CL.mapJobId = Ev.mapJobId 
   And CL.ClassificationID = Lv.ClassificationID 
WHERE Emp.mapJobID = @intJobID 
 AND ISNULL(Emp.TaxPayerID,'') != '' 
AND CTLS.LeaveStatus = 'Approved' 
 AND CTLS.PeriodTypeCode = 'FULL' 
 AND LPT.ShortDescription in ('Mary Kay Medical Lea') 
AND CL.LongDescription like ('%Corporate%') 
 AND Not Exists (Select * From DataIOGenericFMLA FD2 
 Where FD2.mapJobID = Ev.mapJobID 
 AND FD2.KeyField1 = CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar) 
 AND FD2.KeyField2 = 'LOA' 
 AND FD2.KeyField3 != 'PEN') 
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
  FML Details Record Mapping  LOA DEN   #16 
 
Notes: If a leave event is Closed and all protections in all periods are Denied and we have sent an LOA-PEN row and there are no 
approved leave periods, send the LOA –DEN code combination with the Last Date Worked as the effective date. If Last Date Worked is not 
available, use earliest period begin date as the effective date. 
 
*******************************************************************/ 
Set @varLogMsg = 'FML Details Record Mapping - LOA DEN Leave Event Closed' 
 
 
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
 Field1,								-- Employee Number (TCS) (Field1) 
 Field2,								-- Leave Event Number    (Field2) 
 Field3,                                -- Employee First Name   (Field3) 
 Field4,                                -- Employee Last Name    (Field4) 
 Field5,                                -- Effective Date   (Field5) 
 Field6,                                -- File Action  (Field6) 
 Field7,                                -- File Action Reason    (Field7) 
 Field8,                                -- Return to work date  (Field8) 
 Field9,                                -- Return to work status  (Field9) 
 Field10,                               -- End Date      (Field 10) - For reference 
 Field50 
 ) 
SELECT DISTINCT 
 @intJobID,                             -- mapJobID 
 @intJobRunLogID,                       -- mapJobRunLogID 
 0,                                     -- mapDirectionFlag 
 @intSystemID,                          -- mapSystemID 
 @intClientID,                          -- mapClientID 
 'D',                                   -- mapRecordType 
 NULL,                                  -- mapActionCode 
 NULL,                                  -- mapErrorCode 
 CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar),                       -- KeyField1 
 'LOA',                                     -- KeyField2 
 'DEN',                                     -- KeyField3 
 RTRIM(Emp.EmployeeID),                     -- Employee Number  (Field1) 
 RIGHT('00000000' + RTRIM(Ev.EventID), 10), -- EventID    (Field2) 
 Emp.FirstName,                             -- First Name   (Field3) 
 Emp.LastName,                              -- Last Name   (Field4) 
 CASE 
 WHEN ISNULL(EV.LastWorkDate,'')= '' AND Not ISNULL(Ev.RTWDate,'')= '' Then Convert(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112) 
 ELSE Convert(VARCHAR,CAST(ETLS.BeginDate AS DATETIME),112) End,-- Effective Date  (Field5 
 'LOA',										-- File Action   (Field6) 
 'DEN',                                     -- File Reason   (Field7) 
 Case 
 When Ev.RTWDateTypeCode in ('C','V') Then CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112) END,    -- Return To Work Date (Field8) 
 CASE 
 WHEN Ev.RTWDateTypeCode in ('C') THEN 'Confirmed' 
 WHEN Ev.RTWDateTypeCode in ('V') THEN 'Verified' END,              -- Return To Work Status (Field9) 
 CONVERT(VARCHAR(8),CAST(Lv.EndDate AS DATETIME),112),              -- End Date (Field10) 
 Lv.PeriodTypeCode													-- Period Type Code (Field50) 
 
FROM DataIOFMLEvent Ev 
 INNER JOIN DataIOFMLEmployee Emp 
  On Emp.mapJobID   = Ev.mapJobID 
  And  Emp.PartyID   = Ev.EmployeePartyID 
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl 
  ON  Rfl.ID    = Ev.ReasonForLeaveID 
  AND  Rfl.mapJobID  = @intJobID 
 INNER JOIN #TmpLeaveStatus CTLS 
  on CTLS.EventID = Ev.EventID 
  AND CTLS.LeaveStatus in ('Denied', 'Approved') 
  AND CTLS.PeriodID = (SELECT MAX(CTLS2.PeriodID) 
   FROM #TmpLeaveStatus CTLS2 
   Where CTLS2.EventID = Ev.EventID 
    AND CTLS2.LeaveStatus in ('Denied', 'Approved')) 
  INNER JOIN DataIOFMLLeave LV 
  ON LV.mapJobID = Emp.mapJobID 
  AND LV.EventID = Ev.EventID 
  AND LV.PeriodID = CTLS.PeriodID 
 INNER JOIN #TmpLeaveClassification ETLS 
  on ETLS.EventID = Ev.EventID 
  And ETLS.ClassificationID = Lv.ClassificationID 
 
 INNER JOIN #TmpFullLeave CFLS 
  on CFLS.EventID = Ev.EventID 
  AND CFLS.LeaveStatus in ('Denied', 'Approved') 
  AND CFLS.CurrentLeave = 1 
WHERE Emp.mapJobID = @intJobID 
 AND ISNULL(Emp.TaxPayerID,'') != '' 
 AND Ev.OpenLeaveIndicatorCode = 'C' 
 AND Ev.RTWDateTypeCode = 'C' 
 AND EV.RTWDate Is Not Null 
 --AND LV.PeriodTypeCode in ('FULL','INT') 
 AND Not Exists (Select * 
    From #TmpLeaveStatus ETLS 
    Where ETLS.EventID = LV.EventID 
    AND ETLS.LeaveStatus in ('Approved')) 
  AND Exists (Select * 
    From #TmpLeaveStatus ETLS 
    Where ETLS.EventID = LV.EventID 
    AND ETLS.LeaveStatus in ('Pending')) 
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
  FML Details Record Mapping  LOA DEN   #16 
 
Notes: If a leave event is closed without a confirmed RTW being coded and has had approved period(s), 
we would send LOA –DEN code combination with a date that is equivalent to the end date of the last approved period + 1 
 
*******************************************************************/ 
/******************************************************************************
Rule  16: LOA – DEN code
The effective date should be the last effective date that was previously sent.
******************************************************************************/
Select 
	cast(Field2 as int) as EventID,
	Max(Field5) as Last_Effective_Date
into #LED 
From ArchiveDataIOGenericFMLAHistory h
	where mapJobId = @intJobID
		And H.mapArchiveIsCurrent = 1
Group by 	
   Field2

Set @varLogMsg = 'FML Details Record Mapping - LOA DEN Leave Event Closed' 
 
 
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
 Field1,								-- Employee Number (TCS) (Field1) 
 Field2,								-- Leave Event Number    (Field2) 
 Field3,                                -- Employee First Name   (Field3) 
 Field4,                                -- Employee Last Name    (Field4) 
 Field5,                                -- Effective Date   (Field5) 
 Field6,								-- File Action  (Field6) 
 Field7,                                -- File Action Reason    (Field7) 
 Field8,                                -- Return to work date  (Field8) 
 Field9,								-- Return to work status  (Field9) 
 Field25,                               -- End Date     
 Field50 
 ) 
SELECT DISTINCT 
 @intJobID,                             -- mapJobID 
 @intJobRunLogID,             -- mapJobRunLogID 
 0,     -- mapDirectionFlag 
 @intSystemID,                          -- mapSystemID 
 @intClientID,                          -- mapClientID 
 'D',									-- mapRecordType 
 NULL,   -- mapActionCode 
 NULL,                                  -- mapErrorCode 
 CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar),                       -- KeyField1 
 'LOA',                                     -- KeyField2 
 'DEN',                                     -- KeyField3 
 RTRIM(Emp.EmployeeID),                     -- Employee Number  (Field1) 
 RIGHT('00000000' + RTRIM(Ev.EventID), 10), -- EventID    (Field2) 
 Emp.FirstName,                             -- First Name   (Filed3) 
 Emp.LastName,                              -- Last Name   (Filed4) 
-- CASE 
---- WHEN CFLS.LeaveStatus = 'Denied' AND Ev.RTWDateTypeCode != 'C' THEN 
----         ( select Convert(VARCHAR(8),CAST(DateAdd(Day,1,MAX(EndDate)) AS DATETIME),112) 
----          from DataIOFMLLeave DFML 
----          where DFML.mapJobID = EV.mapJobID 
----           and DFML.EventID = Ev.EventID 
----           And DFML.CurrentStatus = 'Approved' 
----) ELSE Convert(VarChar(8),GETDATE(),112) END, 
--WHEN Ev.OpenLeaveIndicatorCode = 'C' AND ISNULL(Ev.RTWDate,'') = '' 
--    THEN ( select Convert(VARCHAR(8),CAST(DateAdd(Day,1,MAX(EndDate)) AS DATETIME),112) 
--          from #TmpLeaveStatus DFML 
--          where DFML.EventID = Ev.EventID) 
--    --THEN ( select Convert(VARCHAR(8),CAST(DateAdd(Day,1,MAX(EndDate)) AS DATETIME),112) 
--    --      from DataIOFMLLeave DFML 
--    --      where DFML.mapJobID = EV.mapJobID 
--    --       and DFML.EventID = Ev.EventID 
--    --       And DFML.CurrentStatus = 'Approved') 
--    ELSE Convert(VarChar(8),@dteRunDate,112) END, 
 --CASE 
 --WHEN ISNULL(EV.LastWorkDate,'')= '' AND Not ISNULL(Ev.RTWDate,'')= '' Then Convert(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112) End,-- Effective Date  (Field5 

 LED.Last_Effective_Date as Effective_Date,	-- Effective_Date	(Filed5)

 'LOA',                                     -- File Action   (Field6) 
 'DEN',             -- File Reason   (Field7) 
 Case 
 When Ev.RTWDateTypeCode in ('C','V') Then CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112) END,    -- Return To Work Date (Field8) 
 CASE 
 WHEN Ev.RTWDateTypeCode in ('C') THEN 'Confirmed' 
 WHEN Ev.RTWDateTypeCode in ('V') THEN 'Verified' END,        -- Return To Work Status (Field9)
  
 --CONVERT(VARCHAR(8),CAST(Lv.EndDate AS DATETIME),112),				-- End Date (Field10) 
 CONVERT(VARCHAR(8),DateAdd(Day,1,CAST(LAP.EndDate AS DATE)),112) as End_Date,

 Lv.PeriodTypeCode													-- Period Type Code (Field50) 
 
FROM DataIOFMLEvent Ev 
 INNER JOIN DataIOFMLEmployee Emp 
  On Emp.mapJobID   = Ev.mapJobID 
  And  Emp.PartyID   = Ev.EmployeePartyID 
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl 
  ON  Rfl.ID    = Ev.ReasonForLeaveID 
  AND  Rfl.mapJobID  = @intJobID 
 INNER JOIN #TmpLeaveStatus CTLS 
  on CTLS.EventID = Ev.EventID 
  AND CTLS.LeaveStatus in ('Denied', 'Approved') 
  AND CTLS.PeriodID = (SELECT MAX(CTLS2.PeriodID) 
   FROM #TmpLeaveStatus CTLS2 
   Where CTLS2.EventID = Ev.EventID 
    AND CTLS2.LeaveStatus in ('Denied', 'Approved')) 
 INNER JOIN DataIOFMLLeave LV 
  ON LV.mapJobID = Emp.mapJobID 
  AND LV.EventID = Ev.EventID 
  AND LV.PeriodID = CTLS.PeriodID 
 INNER JOIN #TmpFullLeave CFLS 
  on CFLS.EventID = Ev.EventID 
  AND CFLS.LeaveStatus in ('Denied', 'Approved') 
  AND CFLS.CurrentLeave = 1 


/**********************************************************
last approved period 
***********************************************************/
	Left JOIN #TmpLeaveStatus LAP
	on LAP.EventID = Ev.EventID 
	AND LAP.CurrentLeave = 1 
/***********************************************************/
	INNER JOIN #LED LED 
	on LED.EventID Like CAST(Ev.EventID as Varchar) + '%' 


WHERE Emp.mapJobID = @intJobID 
 AND ISNULL(Emp.TaxPayerID,'') != '' 
 AND Ev.OpenLeaveIndicatorCode = 'C' 
 AND Ev.RTWDateTypeCode != 'C' 
-- AND EV.RTWDate Is Null 
 --AND LV.PeriodTypeCode in ('FULL','INT') 
 AND Exists (Select * 
    From #TmpLeaveStatus ETLS 
    Where ETLS.EventID = LV.EventID 
    AND ETLS.LeaveStatus in ('Approved')) 
 
Drop table #LED

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
  FML Details Record Mapping  LOA DEN   #16b
 
Notes: If a leave event is closed without a confirmed RTW being coded and has had approved period(s), 
we would send LOA –DEN code combination with a date that is equivalent to the end date of the last approved period + 1 
 
*******************************************************************/ 
/******************************************************************************
Rule  16: LOA – DEN code
The effective date should be the last effective date that was previously sent.
******************************************************************************/
Set @varLogMsg = 'FML Details Record Mapping - LOA DEN Leave Event Closed' 

Select
	cast(Field2 as int) as EventID,
	Max(Field5) as Last_Effective_Date
Into #LEDDen
From ArchiveDataIOGenericFMLAHistory H
Where	mapJobId = @intJobID
	And mapJobRunLogID = (Select Max (H2.mapJobRunLogID)
							From ArchiveDataIOGenericFMLAHistory H2
							where mapJobId = @intJobID
							And H2.KeyField1 = H.KeyField1
							and H2.mapErrorCode is NULL
							AND H2.mapActionCode in ('N','C'))
	And Not Exists (Select *
							From ArchiveDataIOGenericFMLAHistory H2
							where mapJobId = @intJobID
							And H2.Field2 = H.Field2
							And Not (	H2.KeyField2 = 'LOA'
									And H2.KeyField3 = 'PEN')
							and H2.mapErrorCode is NULL
							AND H2.mapActionCode in ('N','C'))

	And H.KeyField2 = 'LOA'
	And H.KeyField3 = 'PEN'
Group by
	Field2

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
	Field1,								-- Employee Number (TCS) (Field1) 
	Field2,								-- Leave Event Number    (Field2) 
	Field3,                                -- Employee First Name   (Field3) 
	Field4,                                -- Employee Last Name    (Field4) 
	Field5,                                -- Effective Date   (Field5) 
	Field6,								-- File Action  (Field6) 
	Field7,                                -- File Action Reason    (Field7) 
	Field8,                                -- Return to work date  (Field8) 
	Field9,								-- Return to work status  (Field9) 
	Field25,                               -- End Date     
	Field50) 
SELECT DISTINCT
	@intJobID,																									-- mapJobID
	@intJobRunLogID,																							-- mapJobRunLogID
	0,																											-- mapDirectionFlag
	@intSystemID,																								-- mapSystemID
	@intClientID,																								-- mapClientID
	'D',																										-- mapRecordType
	NULL,																										-- mapActionCode
	NULL,																										-- mapErrorCode
	CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar),													-- KeyField1
	'LOA',																										-- KeyField2
	'DEN',																										-- KeyField3
	RTRIM(Emp.EmployeeID),																						-- Employee Number (Field1)
	RIGHT('00000000' + RTRIM(Ev.EventID), 10),																	-- EventID (Field2)
	Emp.FirstName,																								-- First Name (Field3)
	Emp.LastName,																								-- Last Name (Field4)
	CASE
		When ISNULL(EV.LastWorkDate,'')<> '' Then Convert(VARCHAR(8),CAST(EV.LastWorkDate AS DATETIME),112)
		Else Convert(VARCHAR(8),Cast (CFLS.BeginDate As Date),112)
	End,																										-- Effective Date (Field5
	'LOA',																										-- File Action (Field6)
	'DEN',																										-- File Reason (Field7)
	Case
		When Ev.RTWDateTypeCode in ('C','V') Then CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112) 
	END,																										-- Return To Work Date (Field8)
	CASE
		WHEN Ev.RTWDateTypeCode in ('C') THEN 'Confirmed'
		WHEN Ev.RTWDateTypeCode in ('V') THEN 'Verified'
	END,																										-- Return To Work Status (Field9)
	CONVERT(VARCHAR(8),CAST(Lv.EndDate AS DATETIME),112),														-- End Date (Field10)
	Lv.PeriodTypeCode																							-- Period Type Code (Field50)
FROM DataIOFMLEvent Ev
INNER JOIN DataIOFMLEmployee Emp
	On Emp.mapJobID = Ev.mapJobID
	And Emp.PartyID = Ev.EmployeePartyID
LEFT JOIN DataIOFMLRefReasonForLeave Rfl
	ON Rfl.ID = Ev.ReasonForLeaveID
	AND Rfl.mapJobID = @intJobID
INNER JOIN #TmpLeaveStatusDen CTLS
	on CTLS.EventID = Ev.EventID
	AND CTLS.LeaveStatus in ('Denied', 'Approved')
	AND CTLS.PeriodID = (SELECT MAX(CTLS2.PeriodID)
						FROM #TmpLeaveStatusDen CTLS2
						Where CTLS2.EventID = Ev.EventID
						AND CTLS2.LeaveStatus in ('Denied', 'Approved'))
INNER JOIN DataIOFMLLeave LV
	ON LV.mapJobID = Emp.mapJobID
	AND LV.EventID = Ev.EventID
	AND LV.PeriodID = CTLS.PeriodID
left JOIN #LEDDen LEDDen
	on LEDDen.EventID Like CAST(Ev.EventID as Varchar) + '%'
Left JOIN #TmpLeaveClassification ETLS
	on ETLS.EventID = Ev.EventID
	And ETLS.ClassificationID = Lv.ClassificationID
INNER JOIN #TmpFullLeave CFLS
	on CFLS.EventID = Ev.EventID
	AND CFLS.LeaveStatus in ('Denied', 'Approved')
	AND CFLS.CurrentLeave = 1
WHERE	Emp.mapJobID = @intJobID
	AND ISNULL(Emp.TaxPayerID,'') != ''
	AND Ev.OpenLeaveIndicatorCode = 'C'
	AND Ev.RTWDateTypeCode = 'C'
	AND EV.RTWDate Is Not Null
	AND Not Exists (Select *
					From #TmpLeaveStatus ETLS
					Where ETLS.EventID = LV.EventID
					AND ETLS.LeaveStatus in ('Approved'))
	And LEDDen.EventId Is Not Null
	And Not Exists (Select *
					From DataIOGeneric D
					Where D.mapJobId = @intJobID
					And D.KeyField1 = CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar)
					And D.KeyField2 = 'LOA'
					And D.KeyField3 = 'DEN')

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
 
  FML Details Record Mapping  RFL CAN   #17 A
 
Notes: If a leave event is cancelled and we have sent a pending row for the leave, send an action of RFL and reason of CNL with the effective 
 date being the report run date. 
 
*******************************************************************/ 
Set @varLogMsg = 'FML Details Record Mapping - RFL/CNL Leave Event Cancelled' 
 
 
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
 Field1,						-- Employee Number (TCS) (Field1) 
 Field2,                        -- Leave Event Number    (Field2) 
 Field3,						-- Employee First Name   (Field3) 
 Field4,                        -- Employee Last Name    (Field4) 
 Field5,                        -- Effective Date   (Field5) 
 Field6,                        -- File Action    (Field6) 
 Field7,                        -- File Action Reason    (Field7) 
 Field8,  -- Return to work date   (Field8) 
 Field9,                        -- Return to work status (Field9) 
 Field10,                       -- End Date     (Field 10) - For reference 
 Field50 
 ) 
SELECT DISTINCT 
 @intJobID,									-- mapJobID 
 @intJobRunLogID,                           -- mapJobRunLogID 
 0,											-- mapDirectionFlag 
 @intSystemID,								-- mapSystemID 
 @intClientID,								-- mapClientID 
 'D',										-- mapRecordType 
 NULL,										-- mapActionCode 
 NULL,										-- mapErrorCode 
 CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar),        -- KeyField1 
 'RFL',										-- KeyField2 
 'CNL',										-- KeyField3 
 RTRIM(Emp.EmployeeID),                     -- Employee Number  (Field1) 
 RIGHT('00000000' + RTRIM(Ev.EventID), 10), -- EventID   (Field2) 
 Emp.FirstName,                             -- First Name  (Filed3) 
 Emp.LastName,                              -- Last Name  (Filed4) 
 CASE 
 WHEN CFLS.LeaveStatus in ('Denied', 'Cancelled') AND Ev.RTWDateTypeCode != 'C' AND ISNULL(Ev.EndDate,'3000-12-31') != '3000-12-31' 
 THEN (select Convert(VARCHAR(8),CAST(DateAdd(Day,1,MAX(EndDate)) AS DATETIME),112) 
   from DataIOFMLLeave DFML 
            where DFML.mapJobID = EV.mapJobID 
    and DFML.EventID = Ev.EventID 
                and DFML.CurrentStatus = 'Approved') 
 WHEN Not Exists (Select EventID from #TmpLeaveStatus where #TmpLeaveStatus.EventID = EV.EventID) THEN TPEN.Field5 
 --WHEN CTLS.LeaveStatus = 'Approved' AND ISNULL(Lv.EndDate,'3000-12-31')= '3000-12-31' Then Convert(VARCHAR(8),CAST(DateAdd(Day,1,Lv.RequestDate) AS DATETIME),112) 

 ----WHEN CTLS.LeaveStatus = 'Approved' Then Convert(VARCHAR(8),CAST(DateAdd(Day,1,Lv.EndDate) AS DATETIME),112) 
 ELSE Convert(VarChar(8),@dteRunDate,112) END,-- Effective Date  (Field5) 
 'RFL',										-- File Action   (Field6) 
 'CNL',										-- File Reason   (Field7) 
 Null, -- Return To Work Date (Field8) 
 Null,										-- Return To Work Status (Field9) 
 Null,										-- End Date (Field10) 
 Lv.PeriodTypeCode                          -- Ev.RTWDateTypeCode (Field50) 
 
FROM DataIOFMLEvent Ev 
 INNER JOIN DataIOFMLEmployee Emp 
  On Emp.mapJobID   = Ev.mapJobID 
  And  Emp.PartyID   = Ev.EmployeePartyID 

 LEFT JOIN DataIOFMLRefReasonForLeave Rfl 
  ON  Rfl.ID    = Ev.ReasonForLeaveID 
  AND  Rfl.mapJobID  = @intJobID 

 INNER JOIN #TmpFullLeave CTLS 
  on CTLS.EventID = Ev.EventID 
  --AND CTLS.CurrentLeave = 1 
 INNER JOIN DataIOFMLLeave LV 
  ON LV.mapJobID = Emp.mapJobID 
  AND LV.EventID = Ev.EventID 
  AND LV.PeriodID = CTLS.PeriodID 
 INNER JOIN #TmpFullLeave CFLS 
  ON CFLS.EventID = Ev.EventID 
 AND CFLS.LeaveStatus in ('Denied','Cancelled') 
 INNER JOIN #TmpPENDates TPEN 
  ON TPEN.Field2 = Ev.EventID 
 and    TPEN.Latest = 1 
 
WHERE Emp.mapJobID = @intJobID 
--AND CTLS.LeaveStatus = 'Denied' 
 AND ISNULL(Emp.TaxPayerID,'') != '' 
 AND Ev.OpenLeaveIndicatorCode = 'C' 
 AND Not (Ev.RTWDateTypeCode = 'C' 
   And Ev.RTWDate Is Not Null) 
 --AND Exists (Select * 
 --   From #TmpLeaveStatus ETLS 
 --   Where ETLS.EventID = LV.EventID 
 --   AND ETLS.LeaveStatus = 'Pending') 
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 


/****************************************************************** 
 
  FML Details Record Mapping  RFL CAN   #17 - B
 
Notes: If it is a leave period that is cancelled and there has been a previously approved leave row sent, we would not 
  send another row unless the leave is closed or there is another approved period that would require different Action/Reason codes. 
 
*******************************************************************/ 
Set @varLogMsg = 'FML Details Record Mapping - RFL/CNL Leave Event Cancelled' 
 
 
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
 Field1,						-- Employee Number (TCS) (Field1) 
 Field2,                        -- Leave Event Number    (Field2) 
 Field3,						-- Employee First Name   (Field3) 
 Field4,                        -- Employee Last Name    (Field4) 
 Field5,                        -- Effective Date   (Field5) 
 Field6,                        -- File Action    (Field6) 
 Field7,     -- File Action Reason    (Field7) 
 Field8,                        -- Return to work date   (Field8) 
 Field9,                        -- Return to work status (Field9) 
 Field10,                       -- End Date     (Field 10) - For reference 
 Field50 
 ) 
SELECT DISTINCT 
 @intJobID,									-- mapJobID 
 @intJobRunLogID,                           -- mapJobRunLogID 
 0,											-- mapDirectionFlag 
 @intSystemID,								-- mapSystemID 
 @intClientID,								-- mapClientID 
 'D',										-- mapRecordType 
 NULL,										-- mapActionCode 
 NULL,										-- mapErrorCode 
 CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar),        -- KeyField1 
 'RFL',										-- KeyField2 
 'CNL',										-- KeyField3 
 RTRIM(Emp.EmployeeID),                     -- Employee Number  (Field1) 
 RIGHT('00000000' + RTRIM(Ev.EventID), 10), -- EventID   (Field2) 
 Emp.FirstName,                             -- First Name  (Filed3) 
 Emp.LastName,                              -- Last Name  (Filed4) 
 convert(varchar(10),convert(datetime,TPEN.Field5),112),
 --case
	--when CFLS.LeaveStatus in ('Denied', 'Cancelled') AND Ev.RTWDateTypeCode != 'C' AND ISNULL(Ev.EndDate,'3000-12-31') != '3000-12-31' 
	--	then  convert(varchar(8),dateadd(dd,1,convert(datetime,TPEN.Field5)),112)
	--else
	--	Convert(VarChar(8),@dteRunDate,112)
	--end,
 --CASE 
 --WHEN CFLS.LeaveStatus in ('Denied', 'Cancelled') AND Ev.RTWDateTypeCode != 'C' AND ISNULL(Ev.EndDate,'3000-12-31') != '3000-12-31' 
 --THEN (select Convert(VARCHAR(8),CAST(DateAdd(Day,1,MAX(EndDate)) AS DATETIME),112) 
 --  from DataIOFMLLeave DFML 
 --           where DFML.mapJobID = EV.mapJobID 
 --   and DFML.EventID = Ev.EventID 
 --               and DFML.CurrentStatus = 'Approved') 
 --WHEN Not Exists (Select EventID from #TmpLeaveStatus where #TmpLeaveStatus.EventID
 --= EV.EventID) THEN TPEN.Field5 
 ----WHEN CTLS.LeaveStatus = 'Approved' AND ISNULL(Lv.EndDate,'3000-12-31')= '3000-12-31' Then Convert(VARCHAR(8),CAST(DateAdd(Day,1,Lv.RequestDate) AS DATETIME),112) 

 ------WHEN CTLS.LeaveStatus = 'Approved' Then Convert(VARCHAR(8),CAST(DateAdd(Day,1,Lv.EndDate) AS DATETIME),112) 
 --ELSE Convert(VarChar(8),@dteRunDate,112) END,-- Effective Date  (Field5) 
 'RFL',										-- File Action   (Field6) 
 'CNL',										-- File Reason   (Field7) 
 Null, -- Return To Work Date (Field8) 
 Null,										-- Return To Work Status (Field9) 
 Null,										-- End Date (Field10) 
 Lv.PeriodTypeCode                          -- Ev.RTWDateTypeCode (Field50) 
 
FROM DataIOFMLEvent Ev 
 INNER JOIN DataIOFMLEmployee Emp 
  On Emp.mapJobID   = Ev.mapJobID 
  And  Emp.PartyID   = Ev.EmployeePartyID 
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl 
  ON  Rfl.ID    = Ev.ReasonForLeaveID 
  AND  Rfl.mapJobID  = @intJobID 
 INNER JOIN #TmpFullLeave CTLS 
  on CTLS.EventID = Ev.EventID 
  --AND CTLS.CurrentLeave = 1 
 INNER JOIN DataIOFMLLeave LV 
  ON LV.mapJobID = Emp.mapJobID 
  AND LV.EventID = Ev.EventID 
  AND LV.PeriodID = CTLS.PeriodID 
 INNER JOIN #TmpFullLeave CFLS 
  ON CFLS.EventID = Ev.EventID 
	and CFLS.PeriodID = LV.PeriodID
 AND CFLS.LeaveStatus in ('Cancelled') 
 INNER JOIN #TmpAPRDates TPEN 
  ON convert(int,TPEN.Field2) = Ev.EventID 
  and TPEN.PeriodID = LV.PeriodID
 and    TPEN.Latest = 1 
 
WHERE Emp.mapJobID = @intJobID 
 AND ISNULL(Emp.TaxPayerID,'') != '' 
 AND Ev.OpenLeaveIndicatorCode = 'C' 
 AND Not (Ev.RTWDateTypeCode = 'C' 
   And Ev.RTWDate Is Not Null) 
   and not exists (select *
					from #TmpPENDates
					where #TmpPENDates.Field2 = TPEN.Field2
					--and LV.PeriodID = #TmpPENDates.PeriodID
					)
    and not exists (select *
					from #TmpDENDates
					where #TmpDENDates.Field2 = TPEN.Field2
					and LV.PeriodID = #TmpDENDates.PeriodID)


/****************************************************************** 
 
  FML Details Record Mapping  RFL RFL    #18 
      If a leave moves from full to Reduced, we will send an RFL-RFL row with the confirmed RTW date as the effective date. 
 
*******************************************************************/ 
Set @varLogMsg = 'Leave moves from Full to Reduced use RFL as the action code and RFL as the reason code' 
 
 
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
 Field1,							-- Employee Number (TCS)  (Field1) 
 Field2,							-- Leave Event Number   (Field2) 
 Field3,							-- Employee First Name   (Field3) 
 Field4,							-- Employee Last Name   (Field4) 
 Field5,							-- Effective Date    (Field5) 
 Field6,							-- File Action     (Field6) 
 Field7,							-- File Action Reason   (Field7) 
 Field8,							-- Return to work date   (Field8) 
 Field9,                            -- Return to work status  (Field9) 
 Field10,                           -- End Date      (Field 10) 
 Field50,							-- Period Type Code    (Field50) 
 Field51 
 ) 
SELECT DISTINCT 
 @intJobID,                         -- mapJobID 
 @intJobRunLogID,                   -- mapJobRunLogID 
 0,									-- mapDirectionFlag 
 @intSystemID,             -- mapSystemID 
 @intClientID,                      -- mapClientID 
 'D',                               -- mapRecordType 
 NULL,                              -- mapActionCode 
 NULL,                              -- mapErrorCode 
 CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar),              -- KeyField1 
 'RFL',                             -- KeyField2 
 'RFL',                             -- KeyField3 
 RTRIM(Emp.EmployeeID),             -- Employee Number  (Field1) 
 RIGHT('00000000' + RTRIM(Ev.EventID), 10),          -- EventID    (Field2) 
 Emp.FirstName,                     -- First Name   (Filed3) 
 Emp.LastName,						-- Last Name   (Filed4) 
 CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112),                 -- Effective Date  (Field5) 
 --Convert(VARCHAR,CAST(CTLS.BeginDate AS DATETIME),112), 
 'RFL',                             -- File Action   (Field6) 
 'RFL',								-- File Reason   (Field7) 
 Case 
  When Ev.RTWDateTypeCode in ('C','V') Then CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112) END,  -- Return To Work Date (Field8) 
 Case 
 WHEN Ev.RTWDateTypeCode in ('C') THEN 'Confirmed' 
 WHEN Ev.RTWDateTypeCode in ('V') THEN 'Verified' END,              -- Return To Work Status (Field9) 
 CONVERT(VARCHAR(8),CAST(CTLS.EndDate AS DATETIME),112),             -- End Date (Field10) 
 Lv.PeriodTypeCode,                 -- Period Type (Field50) 
 @varLogMsg 
 
FROM DataIOFMLEvent Ev 
 INNER JOIN DataIOFMLEmployee Emp 
  On Emp.mapJobID = Ev.mapJobID 
  And  Emp.PartyID   = Ev.EmployeePartyID 
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl 
  ON  Rfl.ID    = Ev.ReasonForLeaveID 
  AND  Rfl.mapJobID  = @intJobID 
 INNER JOIN #TmpLeaveStatus CTLS 
  on CTLS.EventID = Ev.EventID 
  AND CTLS.EarliestReduced = 1 
 INNER JOIN DataIOFMLLeave LV 
  ON LV.mapJobID = Emp.mapJobID 
  AND LV.EventID = Ev.EventID 
  AND LV.PeriodID = CTLS.PeriodID 
 INNER JOIN #TmpLeaveClassification ETLS 
  on ETLS.EventID = Ev.EventID 
  And ETLS.ClassificationID = Lv.ClassificationID 
 Inner Join DataIOFMLLeaveProtectionStatus LPPS 
On LV.mapJobId = LPPS.mapJobId 
 And LV.EventID  = LPPS.EventID 
And LV.PeriodID = LPPS.PeriodID 
 AND LPPS.ProtectionStatusDescription = 'Approved' 
 And LV.mapErrorCode Is Null 
Left Outer Join DataIOFMLRefLeaveProtectionType LPT 
 On LPT.mapJobID = LPPS.mapJobId 
 And LPT.ProtectionTypeID = LPPS.ProtectionTypeID 
Inner Join DataIOFMLRefLeaveClassification CL 
   On CL.mapJobId = Ev.mapJobId 
   And CL.ClassificationID = Lv.ClassificationID 
 
WHERE Emp.mapJobID = @intJobID 
 AND ISNULL(Emp.TaxPayerID,'') != '' 
 AND CTLS.LeaveStatus = 'Approved' 
 AND CTLS.PeriodTypeCode = 'RED' 
 AND LV.PeriodTypeCode in ('FULL','INT','RED') 
 AND Not Exists (Select * From DataIOGenericFMLA FD2 
 Where FD2.mapJobID = Ev.mapJobID 
 AND FD2.KeyField1 = CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar) 
 AND FD2.KeyField2 = 'LOA' 
 AND FD2.KeyField3 != 'PEN') 
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
  FML Details Record Mapping  RFL - RFL  #19/#20 
 
Notes: If a leave event is closed with the last leave period denied and a confirmed RTW date we would send an RFL – RFL 
  with the confirmed RTW date coded and the Effective date is the end date of the last approved full period +1 
 
  If a leave event is closed and the last approved period is an Intermittent and there is a confirmed RTW date coded, 
  send an RFL/RFL Action /Reason Code combination with an effective date of date of the Confirmed RTW date 
 
 
*******************************************************************/ 
Set @varLogMsg = 'FML Details Record Mapping - RFL RFL Leave Event Closed 1920' 
 
 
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
 Field1,								-- Employee Number (TCS) (Field1) 
 Field2,								-- Leave Event Number    (Field2) 
 Field3,								-- Employee First Name   (Field3) 
 Field4,								-- Employee Last Name    (Field4) 
 Field5,								-- Effective Date   (Field5) 
 Field6,								-- File Action  (Field6) 
 Field7,								-- File Action Reason    (Field7) 
 Field8,								-- Return to work date  (Field8) 
 Field9,								-- Return to work status  (Field9) 
 Field10,								-- End Date      (Field 10) - For reference 
 Field50, 
 Field51 
 ) 
SELECT DISTINCT 
 @intJobID,								-- mapJobID 
 @intJobRunLogID,                       -- mapJobRunLogID 
 0,										-- mapDirectionFlag 
 @intSystemID,                          -- mapSystemID 
 @intClientID,                          -- mapClientID 
 'D',									-- mapRecordType 
 NULL,                                  -- mapActionCode 
 NULL,                                  -- mapErrorCode 
 CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar),                    -- KeyField1 
 'RFL',                                 -- KeyField2 
 'RFL',                                 -- KeyField3 
 RTRIM(Emp.EmployeeID),                 -- Employee Number  (Field1) 
 RIGHT('00000000' + RTRIM(Ev.EventID), 10),-- EventID    (Field2) 
 Emp.FirstName,                            -- First Name   (Filed3) 
 Emp.LastName,                             -- Last Name   (Filed4) 
  CASE 
 WHEN CFLS.LeaveStatus in ('Denied','Cancelled') THEN CONVERT(VARCHAR(8),CAST(DateADD(Day,1,Lv.EndDate) AS DATETIME),112) 
 WHEN CFLS.LeaveStatus in ('Approved','Intermittent') THEN CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112) End,  -- Effective Date  (Field5) 
 'RFL',                                  -- File Action   (Field6) 
 'RFL',                                  -- File Reason   (Field7) 
 Case 
  When Ev.RTWDateTypeCode in ('C','V') Then CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112) END,    -- Return To Work Date (Field8) 
 CASE 
 WHEN Ev.RTWDateTypeCode in ('C') THEN 'Confirmed' 
 WHEN Ev.RTWDateTypeCode in ('V') THEN 'Verified' END,						-- Return To Work Status (Field9) 
 CONVERT(VARCHAR(8),CAST(Lv.EndDate AS DATETIME),112),						-- End Date (Field10) 
 Lv.PeriodTypeCode,															-- Period Type Code (Field50) 
 @varLogMsg 
 
FROM DataIOFMLEvent Ev 
 INNER JOIN DataIOFMLEmployee Emp 
  On Emp.mapJobID   = Ev.mapJobID 
  And  Emp.PartyID   = Ev.EmployeePartyID 
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl 
  ON  Rfl.ID    = Ev.ReasonForLeaveID 
  AND  Rfl.mapJobID  = @intJobID 
 INNER JOIN #TmpLeaveStatus CTLS 
  on CTLS.EventID = Ev.EventID 
  AND CTLS.LeaveStatus in ('Denied', 'Approved') 
  AND CTLS.PeriodID = (SELECT MAX(CTLS2.PeriodID) 
   FROM #TmpLeaveStatus CTLS2 
   Where CTLS2.EventID = Ev.EventID 
    AND CTLS2.LeaveStatus in ('Denied', 'Approved')) 
 INNER JOIN DataIOFMLLeave LV 
  ON LV.mapJobID = Emp.mapJobID 
  AND LV.EventID = Ev.EventID 
  AND LV.PeriodID = CTLS.PeriodID 
 INNER JOIN #TmpFullLeave CFLS 
 on CFLS.EventID = Ev.EventID 
  AND CFLS.LeaveStatus in ('Denied', 'Approved','Cancelled') 
  AND CFLS.CurrentLeave = 1 
WHERE Emp.mapJobID = @intJobID 
 AND ISNULL(Emp.TaxPayerID,'') != '' 
 AND Ev.OpenLeaveIndicatorCode = 'C' 
 AND Ev.RTWDateTypeCode = 'C' 
 AND EV.RTWDate Is Not Null 
 AND LV.PeriodTypeCode in ('FULL','INT') 
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
 
/****************************************************************** 
  FML Details Record Mapping  RFL - RFL  #21 
 
Notes: 21. If a leave event remains open but it is moving from a full to an intermittent leave, 
so the last period is intermittent and there is a confirmed RTW date coded, send an RFL/RFL Action/Reason 
Code combination with an effective date of the Confirmed RTW date. 
 
*******************************************************************/ 
Set @varLogMsg = 'FML Details Record Mapping - RFL RFL Leave Event OPEN - 21' 
 
 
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
 Field1,								-- Employee Number (TCS) (Field1) 
 Field2,								-- Leave Event Number    (Field2) 
 Field3,								-- Employee First Name   (Field3) 
 Field4,								-- Employee Last Name    (Field4) 
 Field5,								-- Effective Date   (Field5) 
 Field6,								-- File Action  (Field6) 
 Field7,								-- File Action Reason    (Field7) 
 Field8,								-- Return to work date  (Field8) 
 Field9,								-- Return to work status  (Field9) 
 Field10,								-- End Date      (Field 10) - For reference 
 Field50, 
 Field51 
 ) 
SELECT DISTINCT 
 @intJobID,                             -- mapJobID 
 @intJobRunLogID,                       -- mapJobRunLogID 
 0,										-- mapDirectionFlag 
 @intSystemID,                          -- mapSystemID 
 @intClientID,                          -- mapClientID 
 'D',									-- mapRecordType 
 NULL,                                  -- mapActionCode 
 NULL,									-- mapErrorCode 
 CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar),-- KeyField1 
 'RFL',                                 -- KeyField2 
 'RFL',                                 -- KeyField3 
 RTRIM(Emp.EmployeeID),                 -- Employee Number  (Field1) 
 RIGHT('00000000' + RTRIM(Ev.EventID), 10),-- EventID (Field2) 
 Emp.FirstName,                        -- First Name   (Filed3) 
 Emp.LastName,                         -- Last Name   (Filed4) 
 CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112),  -- Effective Date  (Field5) 
 'RFL',									-- File Action   (Field6) 
 'RFL',									-- File Reason   (Field7) 
 Case 
 When Ev.RTWDateTypeCode in ('C','V') Then CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112) END,    -- Return To Work Date (Field8) 
 --When Ev.RTWDateTypeCode in ('C','V') Then CONVERT(VARCHAR(8),CAST(DateADD(Day,1,Lv.EndDate) AS DateTime),112) END,    -- Return To Work Date (Field8) 
 CASE 
 WHEN Ev.RTWDateTypeCode in ('C') THEN 'Confirmed' 
 WHEN Ev.RTWDateTypeCode in ('V') THEN 'Verified' END,                  -- Return To Work Status (Field9) 
 CONVERT(VARCHAR(8),CAST(Lv.EndDate AS DATETIME),112),					-- End Date (Field10) 
 Lv.PeriodTypeCode,														-- Period Type Code (Field50) 
 @varLogMsg 
 
FROM DataIOFMLEvent Ev 
 INNER JOIN DataIOFMLEmployee Emp 
  On Emp.mapJobID   = Ev.mapJobID 
  And  Emp.PartyID   = Ev.EmployeePartyID 
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl 
  ON  Rfl.ID    = Ev.ReasonForLeaveID 
  AND  Rfl.mapJobID  = @intJobID 
 INNER JOIN #TmpLeaveStatus CTLS 
  on CTLS.EventID = Ev.EventID 
  --AND CTLS.LeaveStatus in ('Denied', 'Approved') 
  AND CTLS.LeaveStatus in ('Approved') 
  AND CTLS.PeriodID = (SELECT MAX(CTLS2.PeriodID) 
   FROM #TmpLeaveStatus CTLS2 
   Where CTLS2.EventID = Ev.EventID 
    AND CTLS2.LeaveStatus in ('Denied', 'Approved')) 
 INNER JOIN DataIOFMLLeave LV 
  ON LV.mapJobID = Emp.mapJobID 
  AND LV.EventID = Ev.EventID 
 
WHERE Emp.mapJobID = @intJobID 
 AND ISNULL(Emp.TaxPayerID,'') != '' 
 AND Ev.OpenLeaveIndicatorCode = 'O' 
 AND Ev.RTWDateTypeCode = 'C' 
 AND EV.RTWDate Is Not Null 
 AND LV.PeriodTypeCode in ('INT') 
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
  FML Details Record Mapping  RFL - RFL  #22 
 
Notes: 21. If a leave event remains open and Pending but there is a confirmed RTW date coded, send an RFL/RFL Action/Reason 
Code combination with an effective date of the Confirmed RTW date. 
 
*******************************************************************/ 
Set @varLogMsg = 'FML Details Record Mapping - RFL RFL Leave Event OPEN/PEN - 22' 
 
 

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
 Field1,								-- Employee Number (TCS) (Field1) 
 Field2,								-- Leave Event Number    (Field2) 
 Field3,								-- Employee First Name   (Field3) 
 Field4,								-- Employee Last Name    (Field4) 
 Field5,								-- Effective Date   (Field5) 
 Field6,								-- File Action  (Field6) 
 Field7,								-- File Action Reason    (Field7) 
 Field8,								-- Return to work date  (Field8) 
 Field9,								-- Return to work status  (Field9) 
 Field10,								-- End Date      (Field 10) - For reference 
 Field50, 
 Field51 
 ) 
SELECT DISTINCT 
 @intJobID,                             -- mapJobID 
 @intJobRunLogID,                       -- mapJobRunLogID 
 0,										-- mapDirectionFlag 
 @intSystemID,                 -- mapSystemID 
 @intClientID,                          -- mapClientID 
 'D',									-- mapRecordType 
 NULL,                                  -- mapActionCode 
 NULL,                                  -- mapErrorCode 
 CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar),                    -- KeyField1 
 'RFL',                                 -- KeyField2 
 'RFL',                                 -- KeyField3 
 RTRIM(Emp.EmployeeID),                 -- Employee Number  (Field1) 
 RIGHT('00000000' + RTRIM(Ev.EventID), 10),                   -- EventID    (Field2) 
 Emp.FirstName,                         -- First Name   (Filed3) 
 Emp.LastName,                          -- Last Name   (Filed4) 
 CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112),  -- Effective Date  (Field5) 
 'RFL',									-- File Action   (Field6) 
 'RFL',									-- File Reason   (Field7) 
 Case 
  When Ev.RTWDateTypeCode in ('C','V') Then CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112) END,    -- Return To Work Date (Field8) 
  --When Ev.RTWDateTypeCode in ('C','V') Then CONVERT(VARCHAR(8),CAST(DateADD(Day,1,LV.EndDate) AS DATETIME),112) End,    -- Return To Work Date (Field8) 
 CASE 
 WHEN Ev.RTWDateTypeCode in ('C') THEN 'Confirmed' 
 WHEN Ev.RTWDateTypeCode in ('V') THEN 'Verified' END,                  -- Return To Work Status (Field9) 
 CONVERT(VARCHAR(8),CAST(Lv.EndDate AS DATETIME),112),					-- End Date (Field10) 
 Lv.PeriodTypeCode,														-- Period Type Code (Field50) 
 @varLogMsg 
 
FROM DataIOFMLEvent Ev 
 INNER JOIN DataIOFMLEmployee Emp 
  On Emp.mapJobID   = Ev.mapJobID 
  And  Emp.PartyID   = Ev.EmployeePartyID 
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl 
  ON  Rfl.ID = Ev.ReasonForLeaveID 
  AND  Rfl.mapJobID  = @intJobID 
  INNER JOIN #TmpFullLeave TFL 
  ON EV.mapJobID = Emp.mapJobID 
  AND TFL.EventID = EV.EventID 
 --INNER JOIN #TmpLeavePENStatus CTLS 
 -- on CTLS.EventID = Ev.EventID 
 -- AND CTLS.LeaveStatus in ('Pending') 
 -- AND CTLS.PeriodID = (SELECT MAX(CTLS2.PeriodID) 
 --  FROM #TmpLeavePENStatus CTLS2 
 --  Where CTLS2.EventID = Ev.EventID 
 --   AND CTLS2.LeaveStatus in ('Pending')) 
 INNER JOIN DataIOFMLLeave LV 
  ON LV.mapJobID = Emp.mapJobID 
  AND LV.EventID = Ev.EventID 
 
WHERE Emp.mapJobID = @intJobID 
 AND ISNULL(Emp.TaxPayerID,'') != '' 
 AND Ev.OpenLeaveIndicatorCode = 'O' 
 AND Ev.RTWDateTypeCode = 'C' 
 AND EV.RTWDate Is Not Null 
 AND Lv.PeriodTypeCode in ('Full') 
 AND TFL. LeaveStatus in ('Approved','Pending') 
 --AND Exists (Select * 
--   From #TmpLeaveStatus ETLS 
 --   Where ETLS.EventID = LV.EventID 
 --   AND ETLS.LeaveStatus = 'Approved') 
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
--/****************************************************************** 
--  FML Details Record Mapping  RFL - RFL  #22 
 
--Notes: 21. If a leave event remains open and Pending but there is a confirmed RTW date coded, send an RFL/RFL Action/Reason 
--Code combination with an effective date of the Confirmed RTW date. 
 
--*******************************************************************/ 
--Set @varLogMsg = 'FML Details Record Mapping - RFL RFL Leave Event OPEN/PEN - 22' 
 
 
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
-- Field1,                        -- Employee Number (TCS) (Field1) 
-- Field2,                  -- Leave Event Number    (Field2) 
-- Field3,                              -- Employee First Name   (Field3) 
-- Field4,                              -- Employee Last Name    (Field4) 
-- Field5,                              -- Effective Date   (Field5) 
-- Field6,                             -- File Action (Field6) 
-- Field7,                             -- File Action Reason    (Field7) 
-- Field8,                             -- Return to work date  (Field8) 
-- Field9,                              -- Return to work status  (Field9) 
-- Field10,                             -- End Date      (Field 10) - For reference 
-- Field50, 
-- Field51 
-- ) 
--SELECT DISTINCT 
-- @intJobID,                                 -- mapJobID 
-- @intJobRunLogID,                       -- mapJobRunLogID 
-- 0,                                    -- mapDirectionFlag 
-- @intSystemID,                               -- mapSystemID 
-- @intClientID,                               -- mapClientID 
-- 'D',            -- mapRecordType 
-- NULL,                                   -- mapActionCode 
-- NULL,                                   -- mapErrorCode 
-- CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar),                    -- KeyField1 
-- 'RFL',                                  -- KeyField2 
-- 'RFL',                                  -- KeyField3 
-- RTRIM(Emp.EmployeeID),                           -- Employee Number  (Field1) 
-- RIGHT('00000000' + RTRIM(Ev.EventID), 10),                   -- EventID    (Field2) 
-- Emp.FirstName,                        -- First Name   (Filed3) 
-- Emp.LastName,                               -- Last Name   (Filed4) 
-- CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112),  -- Effective Date  (Field5) 
-- 'RFL',          -- File Action   (Field6) 
-- 'RFL',           -- File Reason   (Field7) 
-- Case 
--  When Ev.RTWDateTypeCode in ('C','V') Then CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112) END,    -- Return To Work Date (Field8) 
--  --When Ev.RTWDateTypeCode in ('C','V') Then CONVERT(VARCHAR(8),CAST(DateADD(Day,1,LV.EndDate) AS DATETIME),112) End,    -- Return To Work Date (Field8) 
-- CASE 
-- WHEN Ev.RTWDateTypeCode in ('C') THEN 'Confirmed' 
-- WHEN Ev.RTWDateTypeCode in ('V') THEN 'Verified' END,                   -- Return To Work Status (Field9) 
-- CONVERT(VARCHAR(8),CAST(Lv.EndDate AS DATETIME),112),                -- End Date (Field10) 
-- Lv.PeriodTypeCode,                        -- Period Type Code (Field50) 
-- @varLogMsg 
 
--FROM DataIOFMLEvent Ev 
-- INNER JOIN DataIOFMLEmployee Emp 
--  On Emp.mapJobID   = Ev.mapJobID 
--  And  Emp.PartyID   = Ev.EmployeePartyID 
-- LEFT JOIN DataIOFMLRefReasonForLeave Rfl 
--  ON  Rfl.ID = Ev.ReasonForLeaveID 
--  AND  Rfl.mapJobID  = @intJobID 
--   INNER JOIN #TmpLeavePENStatus CTLS 
--  on CTLS.EventID = Ev.EventID 
--  AND CTLS.LeaveStatus not in ('Pending') 
--  AND CTLS.PeriodID = (SELECT MAX(CTLS2.PeriodID) 
--   FROM #TmpLeavePENStatus CTLS2 
--   Where CTLS2.EventID = Ev.EventID 
--    AND CTLS2.LeaveStatus in ('Pending')) 
-- INNER JOIN DataIOFMLLeave LV 
--  ON LV.mapJobID = Emp.mapJobID 
--  AND LV.EventID = Ev.EventID 
 
--WHERE Emp.mapJobID = @intJobID 
-- AND ISNULL(Emp.TaxPayerID,'') != '' 
-- AND Ev.OpenLeaveIndicatorCode = 'O' 
-- AND Ev.RTWDateTypeCode = 'C' 
-- AND EV.RTWDate Is Not Null 
-- AND Lv.PeriodTypeCode in ('Full') 
 
--Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
--Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/********************************************************************************************** *********
*************************************************************************************/ 
 
 
END Try 
/********************************************************************************************** 
**********************************************************************************************/ 
 
Begin Catch 
 
  --Get the SP Name 
SELECT @varSPName = OBJECT_NAME(@@PROCID)


 
 -- Store the Error Message in the var 
 Select @varMessage = 
  Case @intError 
   When 1 Then 'Error: There was a problem with ' + @varLogMsg + '.' 
   Else 'General Error at ' + Cast(@intError as varchar) 
  End 
 
 --This will Raise the Error with the SP Name :: Error Message Set Above 
 Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'') 
 
 /************************************************************************* 
  Log Error and Conclude Job Logging to mapDataProcessorMonitor 
 *************************************************************************/ 
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0 
 
 
 RaisError(@varMessage, 16, 1) 
 
End Catch 
End 

go
dba.stagetodbo
go
