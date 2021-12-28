Create Procedure [dbo].[sp_TCS_JobLogic_Thomson_Reuters_FMLA_Payroll_RT]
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
Purpose	:	This Proc will run job-specific logic for Thomson_Reuters 5244

Inputs	:	ClientID
		JobID
		TestMode
		AuditMode
		TrackChanges
			
Returns	:	None

Authors	:	Ray Shannon	11-September-2017

History	:	Updated 10/24
			Updated 10/30 - Leave Reason Change Count

Notes	:	FMLA, STD/LTD	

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
Declare @RunDate				DateTime
Declare	@sRunDate				VarChar(8)
Declare	@iRunLogId				Int
Declare @RecCount				Int;

/*
Declare	@intClientID		int
Declare	@intJobID			int
Declare	@intJobRunLogID		int
Declare	@intTestMode		int
Declare	@intAuditMode		int
Declare	@intTrackChanges	int

Set 	@intClientID		= 22043
SET		@intJobID 			= 2678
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
Set @varLogMsg = 'Get RestoreArchiveFromLoadLogID'	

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
	Get TCSDataLoadJobID
*******************************************************************/	
Set @varLogMsg = 'Get TCSDataLoadJobID'	

Exec sp_mapGetDBRegValue @intClientID, 
						@intJobID, 
						'TCSDataLoadJobID',
						@vcRegValue OUTPUT

DECLARE @TCSDataLoadJobID int 
									
If (@vcRegValue Is Null)
Begin
	Set @TCSDataLoadJobID = -1
End
Else
Begin
	Set @TCSDataLoadJobID = Convert (Int, @vcRegValue)
End

Set @vcRegValue = NULL

Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@iRunLogId)
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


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
 Set @dteRunDate = GetDate()                                                                                                      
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
                                                                                                   
                                                                                                    
/******************************************************************                                                                                                      
 Detail Record Mapping - Build Approved Leave List -Non INT                                                                                                      
*******************************************************************/                                                                                                                                                                                           





Set @varLogMsg = 'Detail Record Mapping - Build Approved Leave List - Non INT'																					 
                 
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
                                                                                                      
Into #TmpLeaveStatus                                                                                                     
From DataIOFMLLeaveProtectionStatus LPPS                                                        
 Inner Join DataIOFMLLeave L                                                                                                      
  On L.mapJobId = LPPS.mapJobId                                                                 
  And L.EventID  = LPPS.EventID                                                                                                    
  And L.PeriodID = LPPS.PeriodID                                                                                                      
  And L.mapErrorCode Is Null                                                                                                                                                                                        
Where LPPS.mapJobID = @intJobID                                                                                                      
 And ( LPPS.ProtectionStatusDescription Like '%Approved%')                                                                                                                                                              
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
                       
Update #TmpLeaveStatus                        
Set EarliestLeave = 1                  
From #TmpLeaveStatus T                                     
Where T.EndDate = (Select min (T2.EndDate) From #TmpLeaveStatus T2 Where T2.EventID = T.EventID) 
       
Update #TmpLeaveStatus                   
Set EarliestReduced = 1                                                
From #TmpLeaveStatus T                                                                    
Where T.PeriodID = (Select min (T2.PeriodId) From #TmpLeaveStatus T2 Where T2.EventID = T.EventID AND T2.PeriodTypeCode = 'RED')                               
									  
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                                                                      
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                           
                                                                                                     

/******************************************************************                                                                                                      
 Detail Record Mapping - Build Approved Leave List - INT                                                                                                      
*******************************************************************/                                                                                                      
Set @varLogMsg = 'Detail Record Mapping - Build Approved Leave List - INT'                                                                                                      
                  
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
Into #TmpLeaveStatusINT                                                                                                     
From DataIOFMLLeaveProtectionStatus LPPS                                                        
 Inner Join DataIOFMLLeave L                                                                                                      
  On L.mapJobId = LPPS.mapJobId                                                                 
  And L.EventID  = LPPS.EventID                                                                                                    
 And L.PeriodID = LPPS.PeriodID                                                                                           
           
  And L.mapErrorCode Is Null                                                                                                                                                                                        
Where LPPS.mapJobID = @intJobID                                                                                                      
 And ( LPPS.ProtectionStatusDescription Like '%Approved%')                                                                                                                                                              
 And L.PeriodTypeCode in ('INT')                                                                        
Group By                                                                                                      
 LPPS.EventID,                                                            
 LPPS.PeriodID,                                                                                                  
 L.BeginDate,                                                                                                    
 L.EndDate                                                          
                                                         
  
Update #TmpLeaveStatusINT                                                          
Set CurrentLeave = 1                                                                
From #TmpLeaveStatusINT T                                
Where T.EndDate = (Select max (T2.EndDate) From #TmpLeaveStatusINT T2 Where T2.EventID = T.EventID)                                                                
                       
Update #TmpLeaveStatusINT                        
Set EarliestLeave = 1                                                                                                      
From #TmpLeaveStatusINT T                                     
Where T.EndDate = (Select min (T2.EndDate) From #TmpLeaveStatusINT T2 Where T2.EventID = T.EventID)                                                                    
                                      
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
 SubString (Max (Right ('0000' + Cast (LPPS.PeriodID As VarChar(3)),4) + Case LPPS.ProtectionStatusDescription                                                                 
  When 'Approved' Then '6'+LPPS.ProtectionStatusDescription                                                                                                      
  When 'APPROVED-NON COUNT' Then '5Approved'    
When 'Pending' Then '4'+LPPS.ProtectionStatusDescription           
  When 'Cancelled' Then '3'+LPPS.ProtectionStatusDescription                           
  When 'Denied' Then '2'+LPPS.ProtectionStatusDescription                                                                              
  When 'Cancelled-Error' Then '1Cancelled'                                                                                                                                 
 End),6,25) As LeaveStatus,                                             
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
  And L.PeriodTypeCode not in ('INT')                               
Where LPPS.mapJobID = @intJobID                                                                                                
                                                                                                 
                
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

--**************************************************************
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
 End),6,25) As LeaveStatus,                                             
 L.BeginDate,                
 L.EndDate,       
 0 As CurrentLeave,                                                                                                    
 0 As EarliestLeave                                 
Into #TmpINTLeave                             
      
From DataIOFMLLeaveProtectionStatus LPPS                 
 Inner Join DataIOFMLLeave L          
  On L.mapJobId = LPPS.mapJobId                                                                              
  And L.EventID  = LPPS.EventID                                                                                                      
  And L.PeriodID = LPPS.PeriodID                                  
  And L.mapErrorCode Is Null                                                                                          
  And L.PeriodTypeCode in ('INT')                               
Where LPPS.mapJobID = @intJobID                                                                                                
                                                                                                 
                
Group By                                                                                                      
 LPPS.EventID,                                                       
 LPPS.PeriodID,                                                                                                      
 L.BeginDate,                                                                                                    
 L.EndDate                                              
                
                                                                  
                                                         
Update #TmpINTLeave                                                                                              
Set CurrentLeave = 1                           
From #TmpINTLeave T                                   
Where T.EndDate = (Select max (T2.EndDate) From #TmpINTLeave T2 Where T2.EventID = T.EventID)                                                                                                
                                                                                                  
Update #TmpINTLeave   
Set EarliestLeave = 1                                                                                                      
From #TmpINTLeave T                                                                                                      
Where T.EndDate = (Select min (T2.EndDate) From #TmpINTLeave T2 Where T2.EventID = T.EventID) 

                                                                           
                           
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                                             
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                     
                                                            
                                                                                 
/******************************************************************
	Detail Record Mapping - Build Reduced Leave List
*******************************************************************/
Set @varLogMsg = 'Detail Record Mapping - Build Reduced Leave List'


Select Distinct
	LPPS.EventID,
	LPPS.PeriodID,
	SubString (Max (Right ('0000' + Cast (LPPS.PeriodID As VarChar(3)),4) + Case LPPS.ProtectionStatusDescription
		When 'Approved' Then '6'+LPPS.ProtectionStatusDescription
		When 'APPROVED-NON COUNT' Then '5Approved'
		When 'Pending' Then '4'+LPPS.ProtectionStatusDescription
		When 'Cancelled' Then '3'+LPPS.ProtectionStatusDescription
		When 'Denied' Then '2'+LPPS.ProtectionStatusDescription
		When 'Cancelled-Error' Then '1Cancelled'
		Else '4Pending'
	End),6,25) As LeaveStatus,
	max (L.BeginDate) As BeginDate,
	max (L.EndDate) As EndDate,
	0 As CurrentLeave
Into #TmpIntLeaveStatus
From DataIOFMLLeaveProtectionStatus LPPS
Inner Join DataIOFMLLeave L
	On	L.mapJobId = LPPS.mapJobId
	And L.EventID	 = LPPS.EventID
	And L.PeriodID = LPPS.PeriodID
	And L.mapErrorCode Is Null
Inner Join DataIOFMLRefLeaveClassification LC
	On LC.mapJobId = LPPS.mapJobId
	And LC.ClassificationId = L.ClassificationId
Where LPPS.mapJobID = @intJobID
	And LPPS.ProtectionStatusDescription Like '%Approved%'
	And L.PeriodTypeCode = 'RED'
	And LC.LongDescription = 'FMLA'
Group By
	LPPS.EventID,
	LPPS.PeriodID
Order By
	LPPS.EventID,
	LPPS.PeriodID

Update #TmpIntLeaveStatus
Set CurrentLeave = 1
From #TmpIntLeaveStatus T
Where T.PeriodID = (Select max (T2.PeriodId) From #TmpIntLeaveStatus T2 Where T2.EventID = T.EventID)

Select EventId,
		Min (BeginDate) As BeginDate
Into #TmpIntPeriods
From #TmpIntLeaveStatus
Group By EventId

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                                             
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   
                                                                   
/******************************************************************    
 Detail Record Mapping - Build Classification Earliest Dates Leave List                                                                                                      
*******************************************************************/                                                            
Set @varLogMsg = 'Detail Record Mapping - Build Classification Earliest Dates Leave List'                                                                                                      
                         
Select Distinct                                                          
 LPPS.EventID,                
 Min(L.BeginDate) as BeginDate,                           
 L.ClassificationID             
Into #TmpLeaveClassification          
  
From DataIOFMLLeaveProtectionStatus LPPS                                           
 Inner Join DataIOFMLLeave L      
  On L.mapJobId = LPPS.mapJobId                                                                                                      
  And L.EventID  = LPPS.EventID     
  And L.PeriodID = LPPS.PeriodID                                                              
  And L.mapErrorCode Is Null           
                
Where LPPS.mapJobID = @intJobID                                          
 And ( LPPS.ProtectionStatusDescription Like '%Approved%')                                                                                                                      
 --And L.PeriodTypeCode in ('Full','RED')                            
                
Group By                                                                                      
 LPPS.EventID,                                                                                
 L.ClassificationID                         
                                                                                 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))       
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg            
                                                                           
                                                               
/*******************************************************************      
Detail Record Mapping - Build a temp table of latest Pending records sent                   
*******************************************************************/                                                               
Set @varLogMsg = 'Detail Record Mapping - build Latest Pending Records Sent List'                                                               

Select
   SUBSTRING(cast(KeyField1 as varchar),0,CHARINDEX('-',KeyField1,0)) as field6,
   Field9,
   Row_Number() Over ( Partition By SUBSTRING(cast(KeyField1 as varchar),0,CHARINDEX('-',KeyField1,0)) Order By Field9 Desc) As Latest
Into #TmpPENDates
From ArchiveDataIOGenericFMLAHistory AH
Where AH.mapJobId = @intJobID
   And AH.Field8 = 'USA-Pending Leave'
   And AH.mapActionCode In ('N','C')
   And isNull(AH.mapErrorCode,'80') in ('80')
                                                                 
                                                                 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                                 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                              
                              
/*************************************************                                        
Detail Record Mapping - Building STD Temp Tables                                   
*************************************************/                                                     
                  
Set @varLogMsg = 'Detail Record Mapping - Building STD Temp Tables'                      
                                  
Select                                         
 L.EventID,                            
 L.PeriodID,                     
 L.BeginDate,      
 L.CurrentStatus,             
 Null as LastDate                                        
into #TmpSTDFMLLastBeginDate                                        
                
From DataIOFMLLeave L     
Inner Join DataIOFMLRefLeaveClassification CL              
   On CL.mapJobId = L.mapJobId                      
   And CL.ClassificationID = L.ClassificationID                          
         
Where L.mapJobID = @intJobID      
AND CL.LongDescription like ('%STD%')            
--and L.PeriodTypeCode = 'FULL'                                        
AND L.CurrentStatus = 'Approved'                             
                   
                                        
Update #TmpSTDFMLLastBeginDate                        
Set LastDate = 1                                         
From #TmpSTDFMLLastBeginDate T                         
Where T.PeriodID = (Select max (T2.PeriodId) From #TmpSTDFMLLastBeginDate T2 Where T2.EventID = T.EventID)                             
                                     
                                        
Select                        
 C.ClaimID,                 
 L.EventID,                                         
 L.PeriodID,                                         
 L.BeginDate,                                        
 L.CurrentStatus,                                        
 Null as FirstDate,                        
 L.ClassificationID,
 L.PeriodTypeCode   
                                         
Into #TmpSTDBeginDate                              
                
From DataIOFMLLeave L                                     
Inner Join DataIOFMLEventSTDClaim C                                         
 on L.mapJobID = C.mapJobID and                           
 L.EventID = C.EventID                        
Inner Join DataIOClaimStatus CS   
 On CS.ClaimId = C.ClaimId          
 And CS.mapJobId = C.mapJobID        
 And Convert(VarChar, CS.BeginRowDate,112)<= @dteRunDate                
   And Convert(VarChar, CS.EndRowDate,112)>= @dteRunDate            
 Left Join DataIOFMLEvent E                                
  On E.EventID =  L.EventID                                
  And E.mapJobId = L.mapJobID                                 
  And E.OpenLeaveIndicatorCode = 'O'                                             
                
Where L.mapJobID = @intJobID                                         
--and L.ClassificationID in (2,4098,2562,2050,514,4098)               
--and PeriodTypeCode = 'FULL'                              
                   
                                       
Update #TmpSTDBeginDate     
Set FirstDate = 1                                                    
From #TmpSTDBeginDate T                                                    
Where T.BeginDate = (Select Min (T2.BeginDate) From #TmpSTDBeginDate T2                                         
join #TmpSTDFMLLastBeginDate FML On FML.EventID = T2.EventID       
and FML.LastDate = 1                                        
Where T2.EventID = T.EventID                                    
and T2.BeginDate <= FML.BeginDate                          
-- and T2.BeginDate >= FML.BeginDate   
)                                              
    
Update #TmpSTDBeginDate                                                    
Set FirstDate = 1       
From #TmpSTDBeginDate T                          
Where T.BeginDate = (Select Min (T2.BeginDate) From #TmpSTDBeginDate T2                                         
Where T2.EventID = T.EventID)                                        
and T.EventID not in (Select EventID  from #TmpSTDBeginDate where FirstDate = 1)                                        
                      
Select                                         
 C.ClaimID,    
 L.EventID,                                         
 L.PeriodID,                                         
 L.BeginDate,                     
 L.CurrentStatus,                                        
 Null as FirstDate,                
 L.ClassificationID  
into #TmpSTDApproved  
                
From DataIOFMLLeave L          
Inner Join DataIOFMLEventSTDClaim C    
 on L.mapJobID = C.mapJobID 
	and L.mapJobRunLogID = c.mapJobRunLogID 
	and L.EventID = C.EventID                     
Inner Join DataIOClaimStatus CS       
 On CS.ClaimId = C.ClaimId               
 And CS.mapJobId = C.mapJobID 
 and CS.mapJobRunLogID = C.mapJobRunLogID
  And Convert(VarChar, CS.BeginRowDate,112)<= @dteRunDate                                        
   And Convert(VarChar, CS.EndRowDate,112)>= @dteRunDate                         
 inner Join DataIOFMLEvent E                                
  On E.EventID =  L.EventID                                
  And E.mapJobId = L.mapJobID   
  and e.mapJobRunLogID = l.mapJobRunLogID                                
  And E.OpenLeaveIndicatorCode = 'O'                                             
                
Where L.mapJobID = @intJobID                                         
--and L.ClassificationID in (2,4098,2562,2050,514,4098)                        
--and PeriodTypeCode = 'FULL'                              
and L.CurrentStatus in ('Approved')

/*
This #STDApprovedEndDate table is Pure STD Approved, max End Date and is used in rule
27 for unpaid leave begin/endate (Max Approved STD EndDate +1)
*/

Select  distinct                 
 C.ClaimID,                 
 L.EventID,                                          
 Max(L.EndDate) as EndDate,
 CS.ClaimStatusTypeCode,                                       
 L.ClassificationID,
 L.PeriodTypeCode
 into #STDApprovedEndDate
                
From DataIOFMLLeave L                                     
Inner Join DataIOFMLEventSTDClaim C                                         
 on L.mapJobID = C.mapJobID and                           
 L.EventID = C.EventID                                        
Inner Join DataIOClaimStatus CS   
 On CS.ClaimId = C.ClaimId          
 And CS.mapJobId = C.mapJobID        
 And Convert(VarChar, CS.BeginRowDate,112)<= @dteRunDate                
   And Convert(VarChar, CS.EndRowDate,112)>= @dteRunDate            
 Left Join DataIOFMLEvent E                                
  On E.EventID =  L.EventID                                
  And E.mapJobId = L.mapJobID                                                                            
 Where  CS.ClaimStatusTypeCode in ('PAYINP')
 And L.ClassificationID = 2
 And L.PeriodTypeCode = 'FULL'
 group BY C.ClaimID,L.EventID, CS.ClaimStatusTypeCode, L.ClassificationID, L.PeriodTypeCode

                      
                      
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
  and l.mapJobRunLogID = LPPS.mapjobRunLogID              
  And L.EventID  = LPPS.EventID       
  And L.PeriodID = LPPS.PeriodID                 
  And L.mapErrorCode Is Null   
Where LPPS.mapJobID = @intJobID  
 and LPPS.mapjobrunLogID = @intJobRunLogID       
 And ( LPPS.ProtectionStatusDescription Like '%Pending%')                          
 --And L.PeriodTypeCode in ('Full','RED')        
Group By                
 LPPS.EventID,                                          
 LPPS.PeriodID,                          
 L.BeginDate,                                                                                    
 L.EndDate                      
                     
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))     
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   
/******************************************************************
Build LTD Claim List
*******************************************************************/
Set @varLogMsg = 'Build LTD Claim List'

Select Distinct
	CL.ClaimID,
	Ev.EventID
Into #TmpLTDClaims
From DataIOClaim Cl
Inner Join DataIOClaimantInfo CLI
	On	CLI.SubscriberID = CL.SubscriberID
	And CLI.ClaimID = CL.ClaimID
	And CLI.mapJobID = CL.mapJobID
	and cli.mapJobRunLogID = cl.mapJobRunLogID
Inner Join DataIOMember ME
	On	ME.SubscriberID = CL.SubscriberID
	And ME.mapJobID = CL.mapJobID
	and me.mapJobRunLogID = cl.mapJobRunLogID
Left Join DataIOFMLEventSTDClaim STD
	On STD.mapJobID = Cl.mapJobID
	and std.mapJobRunLogID = cl.mapJobRunLogID
	And STD.ClaimID = CL.ClaimID
Inner Join DataIOFMLEmployee Emp
	On	Emp.mapJobID = CLI.mapJobID
	and emp.mapJobRunLogID = cli.mapJobRunLogID
	And EMP.TaxPayerID = Replace (Me.SSN,'-','')
Inner Join DataIOFMLEvent Ev
	On	Ev.mapJobID = CLI.mapJobID
	and ev.mapJobRunLogID = cli.mapJobRunLogID
	And Ev.EmployeePartyID = EMP.PartyID
	And ABS (DateDiff (day,CLI.LastWorkDate,Ev.LastWorkDate)) < 7
Where CL.mapJobID = @intJobID
	and cl.mapJobRunLogID = @intJobRunLogID
	And CL.AdminAreaCode = 'LTD'
	And STD.ClaimID Is Null

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


/*************************************************                                        
Detail Record Mapping - Building WorkLocationJurisdiction
                                   
*************************************************/                                                     
                    
Set @varLogMsg = 'Detail Record Mapping - Building WorkLocationJurisdiction Temp Tables'                      
	
	create table #WorkStates
	(
      IdentityID int identity(1,1),
      EmployeeID varchar(25),
      WorkStateProvince varchar(25),
	  EmployeeTaxpayerID varchar(25)
	)

	create table #Duplicates
	(
		  EmployeeID varchar(25),
		  MinIdentityID int 
	)

	insert into #WorkStates
	SELECT EmployeeID, WorkStateProvince,EmployeeTaxpayerID
		  FROM dataIOTCSDemo TCS
		  WHERE mapClientID = @intClientID
		  AND mapJobID = @TCSDataLoadJobID

      
	insert into #Duplicates
	select EmployeeID, min(IdentityID)
	from #WorkStates
	group by EmployeeID
	having count(*) > 1

	delete
	from #WorkStates
	where exists (select *
					from #Duplicates
					where #WorkStates.EmployeeID = #Duplicates.EmployeeID
					and #WorkStates.IdentityID != #Duplicates.MinIdentityID)




Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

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
	Field3)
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
	'H',															-- RecordType
	'06957_AMT_WORKDAY_EXTRACT',									-- File ID
	Convert(VarChar(10), @dteRunDate, 101)							-- Run Date


Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************                                           
Notes: 
11. If the Period classification is STD and any other 
	classification and the Leave schedule type is full send Leave of 
	Absence Type USA-Short Term Disability
12.	If the Period classification is STD and any other classification 
and the Leave schedule type is R, for Reduced, send USA-Short Term 
Disability Partial Return to Work                               
*******************************************************************/                                        
                                   
Set @varLogMsg = 'Leave of Absence Type USA-Short Term Disability'                                                                                                   
                 
                                                                                                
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
 Field1,                        -- ADD/CORRECT  (Field1)                      
 Field2,                        -- EMPLOYEE ID   (Field2)                                                              
 Field3,                        -- EMPLOYEE LAST (Field3)     
 Field4,                        -- EMPLOYEE FIRST   (Field4)                                                  
 Field5,						-- WORK_STATE    (Field5)           
 Field6,                        -- LEAVE_ID     (Field6)                               
 Field7,                        -- LEAVE_TYPE   (Field7)                 
 Field8,                        -- LEAVE OF ABSENCE TYPE  (Field8)     
 Field9,                        -- FIRST DAY OF LEAVE   (Field9)                                    
 Field10,                       -- LESTIMATED LAST DATE OF LEAVE (Field10)          
 Field11,                       -- LAST DAY WORKED   (Field11)                   
 Field12,						-- CONFIRMED RTW DATE    (Field12)         
 Field13,                       -- STATUS     (Field13)                                           
 Field14,                       -- REDUCED HOURS   (Field14) 
 Field15,            -- WORK RELATED INDICATOR   (Field15)
 Field20                        -- Leave Change Count (Field20) 
 )                                                       
SELECT DISTINCT                                          
  @intJobID														-- mapJobID           
 ,@intJobRunLogID												-- mapJobRunLogID 
 ,0																-- mapDirectionFlag                                                
 ,@intSystemID													-- mapSystemID                     
 ,@intClientID													-- mapClientID                    
 ,'D'															-- mapRecordType        
 ,NULL															-- mapActionCode                          
 ,NULL															-- mapErrorCode                                                                                                  
 ,CAST(L.EventID as Varchar) + '-'+ CAST(L.PeriodID as Varchar)	-- KeyField1                                       
 ,CASE
	WHEN L.PeriodTypeCode = 'RED' THEN 'USA-Short Term Disability Partial Return to Work'
	WHEN L.PeriodTypeCode = 'FULL' THEN 'USA-Short Term Disability'
	ELSE 'STD KF2 Error'
 END		      												-- KeyField2                     
 ,CASE
	WHEN L.PeriodTypeCode = 'RED' THEN 'USA-Short Term Disability Partial Return to Work'
	WHEN L.PeriodTypeCode = 'FULL' THEN 'USA-Short Term Disability'
	ELSE 'STD KF3 Error'
 END		      												-- KeyField3                                                                                              
 ,null															-- ADD/CORRECT					(Field1) Update in Track Changes (use mapActionCode)                                                                                                
 ,WS.EmployeeID-- EMPLOYEE ID					(Field2)                                                                                                 
 ,EMP.LastName													-- EMPLOYEE LAST				(Field3)
 ,EMP.FirstName													-- EMPLOYEE FIRST				(Field4)                        
 ,WS.WorkStateProvince											-- WORK_STATE					(Field5)
 ,CAST(L.EventID as Varchar)									-- LEAVE_ID 'CLAIMID'			(Field6)           
 
 ,CASE
	WHEN L.PeriodTypeCode = 'RED' THEN 'R'
	WHEN L.PeriodTypeCode = 'FULL' THEN 'C'
	WHEN L.PeriodTypeCode = 'INT' THEN 'Error Out INT'
	ELSE '' 
 END				                							-- LEAVE_TYPE					(Field7)                                                                                              
 
 ,CASE
	WHEN L.PeriodTypeCode = 'RED' THEN 'USA-Short Term Disability Partial Return to Work'
	WHEN L.PeriodTypeCode = 'FULL' THEN 'USA-Short Term Disability'
	WHEN L.PeriodTypeCode = 'INT' THEN 'Error Out INT'
	ELSE '' 
 END		      												-- LEAVE OF ABSENCE TYPE		(Field8)                       
 ,Convert(VarChar(10),Cast(L.BeginDate AS DATETIME),101)		-- FIRST DAY OF LEAVE			(Field9)                        
 ,Convert(VarChar(10),Cast(L.EndDate AS DATETIME),101)         	-- ESTIMATED LAST DATE OF LEAVE	(Field10)                  
 ,Convert(VarChar(10),Cast(EV.LastWorkDate AS DATETIME),101)	-- LAST DAY WORKED				(Field11)                                 
 ,CASE 
	WHEN EV.RTWDateTypeCode = 'C'
	THEN Convert(VarChar(10),Cast(EV.RTWDate AS DATETIME),101)	                       
 END															-- CONFIRMED RTW DATE			(Field12)                                            
 
 ,CASE 
	WHEN EV.OpenLeaveIndicatorCode = 'O' THEN 'OPEN'
	ELSE 'CLOSED' 
 END															-- STATUS						(Field13)                                                                           
 
 ,CASE	
	WHEN L.PeriodTypeCode = 'RED' 
		THEN  L.HoursPerWeekScheduledOffQuantity    
 	ELSE '0'    
 END				           									-- REDUCED HOURS				(Field14) 
 
 ,CASE
	WHEN CTLS.LeaveStatus = 'Approved' 
	 AND CL.LongDescription like ('%WC%') THEN 'Y'
	ELSE 'N'
 END															-- WORK RELATED INDICATOR   	(Field15)
,0																-- LEAVE REASON COUNTER                      
FROM DataIOFMLEvent Ev                          
 INNER JOIN DataIOFMLEmployee Emp   
  ON Emp.mapJobID   = Ev.mapJobID    
  and emp.mapJobRunLogID = ev.mapJobRunLogID                     
  AND  Emp.PartyID   = Ev.EmployeePartyID
  
 LEFT JOIN DataIOFMLEventSTDClaim C 
  ON C.EventID = EV.EventID     
  and c.mapJobID = ev.mapJobID
  and c.mapJobRunLogID = ev.mapJobRunLogID
  
  --right Join DataIOClaimStatus CS                                              
  Left Join DataIOClaimStatus CS
  On CS.ClaimId = C.ClaimId                                              
   And CS.mapJobId = C.mapJobID    
   And Convert(VarChar, CS.BeginRowDate,112)<= @dteRunDate                                         
   And Convert(VarChar, CS.EndRowDate,112)>= @dteRunDate      
 
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl                                                                                                      
  ON  Rfl.ID    = Ev.ReasonForLeaveID                                                                                                       
  AND  Rfl.mapJobID  = ev.mapJobID
  and rfl.mapJobRunLogID = ev.mapJobRunLogID                               
 
 INNER JOIN #TmpLeaveStatus CTLS                                                                                                    
  ON CTLS.EventID = Ev.EventID                                                                                       
  AND (CTLS.CurrentLeave = 1 or CTLS.earliestReduced = 1)               
 
 INNER JOIN DataIOFMLLeave L                                    
  ON L.mapJobID = Emp.mapJobID    
  and l.mapJobRunLogID = emp.mapJobRunLogID             
  AND L.EventID = Ev.EventID                    
  AND L.PeriodID = CTLS.PeriodID                                                                                      
 
 Inner Join DataIOFMLLeaveProtectionStatus LPPS                                                                       
  ON L.mapJobId = LPPS.mapJobId            
  and l.mapJobRunLogID = lpps.mapjobrunlogid                                                                
  AND L.EventID  = LPPS.EventID    
  AND L.PeriodID = LPPS.PeriodID                                                                                                
  AND LPPS.ProtectionStatusDescription = 'Approved'                                       
  AND L.mapErrorCode Is Null                                                                                                    
 
 INNER JOIN #TmpLeaveClassification ETLS                                      
  ON ETLS.EventID = Ev.EventID                                                                                       
  AND ETLS.ClassificationID = L.ClassificationID                          
  
 Left Outer Join DataIOFMLRefLeaveProtectionType LPT  
  ON LPT.mapJobID = LPPS.mapJobId           
  and lpt.mapJobRunLogID = lpps.mapjobrunlogid                                                           
  AND LPT.ProtectionTypeID = LPPS.ProtectionTypeID                                                
 
 Inner Join DataIOFMLRefLeaveClassification CL                                                            
  ON CL.mapJobId = Ev.mapJobId         
  and cl.mapJobRunLogID = ev.mapJobRunLogID        
  AND CL.ClassificationID = L.ClassificationID          
 
 LEFT Join DataIOTCSDemo TCSDemo
	ON Emp.mapJobID = TCSDemo.mapJobId
	and emp.mapJobRunLogID = tcsdemo.mapJobRunLogID
	AND Emp.TaxPayerID = TCSDemo.EmployeeTaxpayerID 
 
 LEFT JOIN #WorkStates WS
  ON WS.EmployeeTaxpayerID = EMP.TaxPayerID	 	

WHERE EV.mapJobID = @intJobID     
	AND C.mapJobRunLogID = @intJobRunLogID                           
	AND L.PeriodTypeCode not in ('INT') 
	AND L.CurrentStatus like ('%Approved%')    
	AND ISNULL(Emp.TaxPayerID,'') != ''                           
	AND CTLS.LeaveStatus = 'Approved'                          
	AND CTLS.PeriodTypeCode NOT IN ('INT')
	AND CL.longDescription like '%STD%' 
	AND L.ClassificationID <> 2
	--AND CS.ClaimStatusTypeCode = 'PAYINP'

        
                                      
                       
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                   
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


/******************************************************************                                           
Notes: 
11. If the Period classification is STD Only                                                       
*******************************************************************/                                        
                                   
Set @varLogMsg = 'Leave of Absence Type USA-Short Term Disability STD Only'                                                                                                   
                 
                                                                                                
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
 Field1,                        -- ADD/CORRECT  (Field1)                      
 Field2,                        -- EMPLOYEE ID   (Field2)                                                            
 Field3,                        -- EMPLOYEE LAST (Field3)     
 Field4,                        -- EMPLOYEE FIRST   (Field4)            
 Field5,						-- WORK_STATE    (Field5)                                                         
 Field6,                        -- LEAVE_ID     (Field6)    
 Field7,                        -- LEAVE_TYPE   (Field7)                                                                         
 Field8,                        -- LEAVE OF ABSENCE TYPE  (Field8)                                         
 Field9,   -- FIRST DAY OF LEAVE   (Field9)                                                                                                
 Field10,             -- LESTIMATED LAST DATE OF LEAVE (Field10)                                          
 Field11,                       -- LAST DAY WORKED   (Field11)                   
 Field12,						-- CONFIRMED RTW DATE    (Field12)         
 Field13,                       -- STATUS     (Field13)        
 Field14,                       -- REDUCED HOURS   (Field14) 
 Field15,                       -- WORK RELATED INDICATOR   (Field15)
 Field20                        -- Leave Change Count (Field20)              
 )      
SELECT DISTINCT                                                        
  @intJobID														-- mapJobID      
 ,@intJobRunLogID												-- mapJobRunLogID                               
 ,0																-- mapDirectionFlag                                
 ,@intSystemID													-- mapSystemID                                                  
 ,@intClientID													-- mapClientID             
 ,'D'															-- mapRecordType               
 ,NULL															-- mapActionCode                 
 ,NULL															-- mapErrorCode                                                                                                  
 ,CAST(L.EventID as Varchar) + '-'+ CAST(L.PeriodID as Varchar) -- KeyField1 
 --,CAST(C.ClaimID as Varchar) --+ '-'+ CAST(L.PeriodID as Varchar)	-- KeyField1                                       
 ,CASE
	WHEN L.PeriodTypeCode = 'RED' THEN 'USA-Short Term Disability Partial Return to Work'
	WHEN L.PeriodTypeCode = 'FULL' THEN 'USA-Short Term Disability'
	ELSE 'STD KF2 Error'
 END		      												-- KeyField2                     
 ,CASE
	WHEN L.PeriodTypeCode = 'RED' THEN 'USA-Short Term Disability Partial Return to Work'
	WHEN L.PeriodTypeCode = 'FULL' THEN 'USA-Short Term Disability'
	ELSE 'STD KF3 Error'
 END		      												-- KeyField3                                                                                              
 ,null															-- ADD/CORRECT					(Field1) Update in Track Changes (use mapActionCode)                                                                                                
 ,WS.EmployeeID-- EMPLOYEE ID					(Field2)                                                                                                 
 ,EMP.LastName													-- EMPLOYEE LAST				(Field3)
 ,EMP.FirstName													-- EMPLOYEE FIRST				(Field4)                        
 ,WS.WorkStateProvince											-- WORK_STATE					(Field5)
 ,CAST(L.EventID as Varchar)									-- LEAVE_ID 'CLAIMID'			(Field6)           
 
 ,CASE
	WHEN L.PeriodTypeCode = 'RED' THEN 'R'
	WHEN L.PeriodTypeCode = 'FULL' THEN 'C'
	WHEN L.PeriodTypeCode = 'INT' THEN 'Error Out INT'
	ELSE '' 
 END				                							-- LEAVE_TYPE					(Field7)                                                                                       
 
 ,CASE
	WHEN L.PeriodTypeCode = 'RED' THEN 'USA-Short Term Disability Partial Return to Work'
	WHEN L.PeriodTypeCode = 'FULL' THEN 'USA-Short Term Disability'
	WHEN L.PeriodTypeCode = 'INT' THEN 'Error Out INT'
	ELSE '' 
 END		      												-- LEAVE OF ABSENCE TYPE		(Field8)                       
 ,Convert(VarChar(10),Cast(L.BeginDate AS DATETIME),101)		-- FIRST DAY OF LEAVE			(Field9)                        
 ,Convert(VarChar(10),Cast(L.EndDate AS DATETIME),101)         	-- ESTIMATED LAST DATE OF LEAVE	(Field10)                                                                                                
 ,Convert(VarChar(10),Cast(LastWorkDate AS DATETIME),101)		-- LAST DAY WORKED				(Field11)
 --,CASE 
	--WHEN EV.RTWDateTypeCode = 'C'
	--THEN Convert(VarChar(10),Cast(EV.RTWDate AS DATETIME),101)	                       
 --END															-- CONFIRMED RTW DATE			(Field12)                                                        
 
 --,CASE 
	--WHEN EV.OpenLeaveIndicatorCode = 'O' THEN 'OPEN'
	--ELSE 'CLOSED' 
 --END															-- STATUS						(Field13)                                                                                              
 
 --,CASE	
	--WHEN L.PeriodTypeCode = 'RED' 
	--	THEN  L.HoursPerWeekScheduledOffQuantity    
 --	ELSE '0'    
 --END				           									-- REDUCED HOURS				(Field14)                                          
 
 --,'N'															-- WORK RELATED INDICATOR   	(Field15)
 --,0	    														-- LEAVE REASON COUNTER                                    
 ,null															-- CONFIRMED RTW DATE			(Field12)           
 ,'OPEN'														-- STATUS						(Field13)                             
 
 ,CASE	
	WHEN L.PeriodTypeCode = 'RED' 
		THEN  L.HoursPerWeekScheduledOffQuantity    
 	ELSE '0'    
 END				   									-- REDUCED HOURS				(Field14)                              
 
 ,'N'
														-- WORK RELATED INDICATOR   	(Field15)
,0																-- LEAVE REASON COUNTER 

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
                                                                    
 --INNER JOIN DataIOFMLEvent EV                                        
 -- ON Emp.mapJobID   = EV.mapJobID     
 -- and emp.mapJobRunLogID = EV.mapJobRunLogID                     
 -- AND  Emp.PartyID   = EV.EmployeePartyID                                        

 Inner Join DataIOFMLRefLeaveClassification CL                 
  On CL.mapJobId = C.mapJobID                                                                                              
  And CL.ClassificationID = 2--Lv.ClassificationID                                            

 Inner Join DataIOSTDClaimCoverage STD                     
  On C.ClaimID = STD.ClaimID                                                 
   And C.mapJobID = STD.mapJobID                                         

 Inner Join #TmpSTDBeginDate SBD                                        
  ON SBD.ClaimID = STD.ClaimID                                           
   and SBD.FirstDate = 1            

 Inner Join DataIOFMLEventSTDClaim FMST            
 on FMST.ClaimID = C.ClaimID
   and FMST.mapJobID = C.mapJobID
  and FMST.mapJobRunLogID = C.mapJobRunLogID 

 Inner Join DataIOFMLLeave L            
 on L.EventID = FMST.EventID
   and L.mapJobID = FMST.mapJobID
  and FMST.mapJobRunLogID = L.mapJobRunLogID              
 
 Inner JOIN #WorkStates WS
  ON WS.EmployeeTaxpayerID = EMP.TaxPayerID	                                                                                         

WHERE C.mapJobID = @intJobID 
 AND C.mapJobRunLogID = @intJobRunLogID                                           
 And C.AdminAreaCode In ('SIS','STD')                                        
 AND (ClaimStatusEventCode = 'OP' or ClaimStatusTypeCode = 'PAYINP') --added PAYINP
 AND Convert(VarChar(10),Cast(L.EndDate AS DATETIME),101) <> '12/31/3000'  
 And L.PeriodTypeCode != 'INT'
 AND L.ClassificationID = 2 
            
                                      
                                                                           
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                              
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
/******************************************************************                      
1.	When the LTD claim is approved and the Benefit Begin date (EP or USR EP +1) is equal 
	to or less than the run date of the file, Send Leave of Absence Type USA-Long Term Disability     
*******************************************************************/                   
                                      
Set @varLogMsg = 'Leave of Absence Type USA-Long Term Disability'                                          
 
Select Distinct mapJobID, MAX(CAST(Field10 as DATE)) as 'Field10', field2
 INTO #tmpSTDMax
	FROM ArchiveDataIOGenericFMLAHistory ARC 
	WHERE	ARC.mapJobID = @intJobID
		AND ARC.KeyField2 in ('USA-Short Term Disability')
	Group by field2,mapJobID 
                                                        
                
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
 Field1,                        -- ADD/CORRECT  (Field1)                      
 Field2,                        -- EMPLOYEE ID   (Field2)                                  
 Field3,                        -- EMPLOYEE LAST (Field3)     
 Field4,                        -- EMPLOYEE FIRST   (Field4)                                                                  
 Field5,						-- WORK_STATE    (Field5)                                    
 Field6,                        -- LEAVE_ID     (Field6)                                                                                                
 Field7,                        -- LEAVE_TYPE   (Field7)                                      
 Field8,                        -- LEAVE OF ABSENCE TYPE  (Field8)                   
 Field9,                        -- FIRST DAY OF LEAVE   (Field9)                                                                          
 Field10,                       -- LESTIMATED LAST DATE OF LEAVE (Field10)                                                         
 Field11,						-- LAST DAY WORKED   (Field11)                                                                  
 Field12,						-- CONFIRMED RTW DATE    (Field12)                                                                                                
 Field13,                       -- STATUS     (Field13)                                                         
 Field14,                       -- REDUCED HOURS   (Field14) 
 Field15,                       -- WORK RELATED INDICATOR   (Field15)
 Field20                        -- Leave Change Count (Field20)
               
 )                                                                
SELECT DISTINCT                                                                                                
 @intJobID														-- mapJobID                                   
 ,@intJobRunLogID												-- mapJobRunLogID                                                         
 ,0																-- mapDirectionFlag       
 ,@intSystemID													-- mapSystemID                    
 ,@intClientID													-- mapClientID                        
 ,'D'															-- mapRecordType                                                                                      
 ,NULL															-- mapActionCode  
 ,NULL															-- mapErrorCode    
 ,CAST(CS.ClaimId as Varchar) + '-1'							-- KeyField1                                       
 ,'USA-Long Term Disability'									-- KeyField2          
 ,'USA-Long Term Disability'									-- KeyField3        
 ,null															-- ADD/CORRECT					(Field1)                                                     
 ,WS.EmployeeID													-- EMPLOYEE ID					(Field2)                
 ,EMP.LastName													-- EMPLOYEE LAST				(Field3)
 ,EMP.FirstName													-- EMPLOYEE FIRST				(Field4)
 ,WS.WorkStateProvince											-- WORK_STATE					(Field5)
,CS.ClaimId													-- LEAVE_ID						(Field6)                                  
 ,'C'			                								-- LEAVE_TYPE					(Field7)                                                              
 ,'USA-Long Term Disability'       								-- LEAVE OF ABSENCE TYPE		(Field8)              
 ,Convert(VarChar(10),Cast(DateAdd(day,1,STD.Field10)	 AS DATETIME),101)			-- FIRST DAY OF LEAVE			(Field9)                                          
 ,Convert(VarChar(10),Cast(DateAdd(day,7,STD.Field10)	 AS DATETIME),101)         	-- ESTIMATED LAST DATE OF LEAVE	(Field10)                                                                      
 ,''															-- LAST DAY WORKED				(Field11)  
 ,''															-- CONFIRMED RTW DATE			(Field12)
 ,'OPEN'														-- STATUS						(Field13)
 ,''															-- REDUCED HOURS				(Field14)
 ,'N' 															-- WORK RELATED INDICATOR   	(Field15)   
 ,0                                                             -- LEAVE CHANGE COUNT			(Field20)                                                            
															 
FROM DataIOClaim C                                  
 
 inner JOIN DataIOClaimantInfo CLI                                    
  On CLI.SubscriberID = C.SubscriberID                                    
   AND CLI.ClaimID = C.ClaimID                    
   AND CLI.mapJobID = C.mapJobID                        
   and cli.mapJobRunLogID = c.mapJobRunLogID
 
 inner JOIN DataIOClaimStatus CS                                              
  On CS.ClaimId = C.ClaimId                        
   AND CS.mapJobId = C.mapJobID   
   and cs.mapJobRunLogID = c.mapJobRunLogID                            
   AND Convert(VarChar, CS.BeginRowDate,112)<= @dteRunDate                        
   AND Convert(VarChar, CS.EndRowDate,112)>= @dteRunDate   
 
 inner JOIN DataIOMember ME                                              
  On C.SubscriberID = ME.SubscriberID     
	AND C.mapJobID = ME.mapJobID  
	and c.mapJobRunLogID = me.mapJobRunLogID             
 
 inner JOIN DataIOFMLEmployee Emp                                    
  On Emp.mapJobID = CLI.mapJobID       
  and emp.mapJobRunLogID = cli.mapJobRunLogID                             
   AND EMP.TaxPayerID = Replace (Me.SSN,'-','')  
 
 inner JOIN DataIOLTDClaimCoverage LTD        
  On C.ClaimID = LTD.ClaimID                                                 
   AND C.mapJobID = LTD.mapJobID
   and c.mapJobRunLogID = ltd.mapJobRunLogID
 
 left JOIN DataIOTCSDemo TCSDemo
	On Emp.mapJobID = TCSDemo.mapJobId
	and emp.mapJobRunLogID = TCSDemo.mapJobRunLogID
	 AND Emp.TaxPayerID = TCSDemo.EmployeeTaxpayerID
 
 inner JOIN #WorkStates WS
  ON WS.EmployeeTaxpayerID = EMP.TaxPayerID
  
   inner Join #tmpSTDMax STD                                              
  On WS.EmployeeID = STD.Field2                                                 
   And C.mapJobID = STD.mapJobID 	 	  	                                                                                                      
             
WHERE C.mapJobID = @intJobID                              
 AND C.mapJobRunLogID = @intJobRunLogID                                          
 And C.AdminAreaCode In ('LTD')  
 And Convert(VarChar(8),Cast(IsNull(DateAdd (Day,1,LTD.UserEliminationPeriodEndDate),DateAdd (Day,1, LTD.PlanEliminationPeriodEndDate)) AS DATETIME),112) <= convert(varchar(8),@dteRunDate,112) -- added for LTO not appearing 
 AND Convert(VarChar(10),Cast(C.BeginRowDate AS DATETIME),112) >= CAST('20180101'as date)-- convert(varchar(8),@dteRunDate,112)               
 AND (ClaimStatusEventCode = 'OP' or ClaimStatusTypeCode = 'PAYINP') --added PAYINP    
 AND ClaimStatusTypeCode NOT IN  ('DECPEN','RLREV')            

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))         
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/******************************************************************                      
1.	When the LTD claim is approved and the Benefit Begin date (EP or USR EP +1) is equal 
	to or less than the run date of the file, Send Leave of Absence Type USA-Long Term Disability     
*******************************************************************/                   
                                               
Set @varLogMsg = 'Leave of Absence Type USA-Long Term Disability Partial Return to Work'                                              

Select Distinct case WHEN ISnumeric(LEFT(ARC.KeyField1,charIndex('-',ARC.KeyField1)-1)) = 1 THEN LEFT(ARC.KeyField1,charIndex('-',ARC.KeyField1)-1) end as 'KF', mapJobID, MAX(CAST(Field10 as DATE)) as 'Field10'
 INTO #tmpSTDMaxPart
	FROM ArchiveDataIOGenericFMLAHistory ARC 
	WHERE	ARC.mapJobID = @intJobID
		AND ARC.KeyField2 in ('USA-Short Term Disability Partial Return to Work')
	Group by KeyField1,field2,mapJobID
                                                        
                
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
 Field1,                        -- ADD/CORRECT  (Field1)            
 Field2,                        -- EMPLOYEE ID   (Field2)                                                                                                
 Field3,                        -- EMPLOYEE LAST (Field3)     
 Field4,                        -- EMPLOYEE FIRST   (Field4)                                                                  
 Field5,						-- WORK_STATE    (Field5)                                                                                                
 Field6,                        -- LEAVE_ID     (Field6)                                                                                                
 Field7,                        -- LEAVE_TYPE   (Field7)                                      
 Field8,                        -- LEAVE OF ABSENCE TYPE  (Field8)                              
 Field9,                        -- FIRST DAY OF LEAVE   (Field9)                                                                          
 Field10,                       -- LESTIMATED LAST DATE OF LEAVE (Field10)                                                         
 Field11,						-- LAST DAY WORKED   (Field11)                                                                  
 Field12,						-- CONFIRMED RTW DATE    (Field12)                                                                                                
 Field13,                       -- STATUS     (Field13)                                                         
 Field14,                       -- REDUCED HOURS   (Field14) 
 Field15,                       -- WORK RELATED INDICATOR   (Field15)
 Field20                        -- Leave Change Count (Field20)
               
 )                                   
SELECT DISTINCT                         
 @intJobID														-- mapJobID                                   
 ,@intJobRunLogID												-- mapJobRunLogID 
 ,0																-- mapDirectionFlag       
 ,@intSystemID													-- mapSystemID                    
 ,@intClientID													-- mapClientID                 
 ,'D'																-- mapRecordType                                                                                      
 ,NULL															-- mapActionCode  
 ,NULL															-- mapErrorCode    
 ,CAST(CS.ClaimId as Varchar) + '-1'							-- KeyField1                                       
 ,'USA-Long Term Disability Partial Return'						-- KeyField2                  
 ,'USA-Long Term Disability Partial Return'						-- KeyField3            
 ,null															-- ADD/CORRECT					(Field1)                                                     
 ,WS.EmployeeID													-- EMPLOYEE ID					(Field2)                
 ,EMP.LastName													-- EMPLOYEE LAST				(Field3)
 ,EMP.FirstName													-- EMPLOYEE FIRST				(Field4)
 ,WS.WorkStateProvince											-- WORK_STATE					(Field5)
 ,CS.ClaimId													-- LEAVE_ID						(Field6)                                  
 ,'I'			                								-- LEAVE_TYPE					(Field7)                                                              
 ,'USA-Long Term Disability Partial Return'     				-- LEAVE OF ABSENCE TYPE		(Field8)              
 ,Convert(VarChar(10),Cast(DateAdd(day,1,STD.Field10)	 AS DATETIME),101)			-- FIRST DAY OF LEAVE			(Field9)                                          
 ,Convert(VarChar(10),Cast(DateAdd(day,7,STD.Field10)	 AS DATETIME),101)         	-- ESTIMATED LAST DATE OF LEAVE	(Field10) 
 ,''															-- LAST DAY WORKED				(Field11)  
 ,''															-- CONFIRMED RTW DATE			(Field12)
 ,'OPEN'														-- STATUS						(Field13)
 ,''															-- REDUCED HOURS				(Field14)
 ,'N' 															-- WORK RELATED INDICATOR   	(Field15)   
 ,0                                                             -- LEAVE CHANGE COUNT			(Field20)                                                            
															 
FROM DataIOClaim C                                  
 
 inner JOIN DataIOClaimantInfo CLI                                    
  On CLI.SubscriberID = C.SubscriberID                                    
   AND CLI.ClaimID = C.ClaimID                    
   AND CLI.mapJobID = C.mapJobID                        
   and cli.mapJobRunLogID = c.mapJobRunLogID
 
 inner JOIN DataIOClaimStatus CS                                              
  On CS.ClaimId = C.ClaimId                        
   AND CS.mapJobId = C.mapJobID   
   and cs.mapJobRunLogID = c.mapJobRunLogID                            
   AND Convert(VarChar, CS.BeginRowDate,112)<= @dteRunDate                                              
   AND Convert(VarChar, CS.EndRowDate,112)>= @dteRunDate   
 
 inner JOIN DataIOMember ME                                              
  On C.SubscriberID = ME.SubscriberID     
	AND C.mapJobID = ME.mapJobID  
	and c.mapJobRunLogID = me.mapJobRunLogID             
 
 inner JOIN DataIOFMLEmployee Emp                                    
  On Emp.mapJobID = CLI.mapJobID       
  and emp.mapJobRunLogID = cli.mapJobRunLogID                             
   AND EMP.TaxPayerID = Replace (Me.SSN,'-','')  
 
 inner JOIN DataIOLTDClaimCoverage LTD        
  On C.ClaimID = LTD.ClaimID                                                 
   AND C.mapJobID = LTD.mapJobID
   and c.mapJobRunLogID = ltd.mapJobRunLogID
 
 left JOIN DataIOTCSDemo TCSDemo
	On Emp.mapJobID = TCSDemo.mapJobId
	and emp.mapJobRunLogID = TCSDemo.mapJobRunLogID
	 AND Emp.TaxPayerID = TCSDemo.EmployeeTaxpayerID
 
 inner JOIN #WorkStates WS
  ON WS.EmployeeTaxpayerID = EMP.TaxPayerID
  
   inner Join #tmpSTDMax STD                                        
  On WS.EmployeeID = STD.Field2                                                 
   And C.mapJobID = STD.mapJobID 	 	  	                                                                           
             
WHERE C.mapJobID = @intJobID                                  
 AND C.mapJobRunLogID = @intJobRunLogID                                          
 And C.AdminAreaCode In ('LTD')  
 And Convert(VarChar(8),Cast(IsNull(DateAdd (Day,1,LTD.UserEliminationPeriodEndDate),DateAdd (Day,1, LTD.PlanEliminationPeriodEndDate)) AS DATETIME),112) <= convert(varchar(8),@dteRunDate,112) -- added for LTO not appearing 
 --AND Convert(VarChar(10),Cast(C.BeginRowDate AS DATETIME),112) >= CAST('20180101'as date)-- convert(varchar(8),@dteRunDate,112)                   
 AND (ClaimStatusEventCode = 'OP' or ClaimStatusTypeCode = 'PAYINP') --added PAYINP    
 AND ClaimStatusTypeCode IN  ('DECPEN','RLREV') 
 AND C.ClaimID in (SELECT KF from #tmpSTDMaxPart)                                        
                                                          
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
/******************************************************************                                                    
HIGH LEVEL 6.
Notes:	The first time a leave row is sent the and the leave 
		period(s) is/are pending send an ADD (A) row with the Leave Absence 
		Type of USA-Pending Leave the begin date of the Period and the end 
		date would be Begin date +6.                                           
                                                                                      
*******************************************************************/                                      
Set @varLogMsg = 'Leave Absence Type of USA-Pending Leave'      
                    
                                                         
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
 Field1,             -- ADD/CORRECT  (Field1)                      
 Field2,                        -- EMPLOYEE ID   (Field2)                                                                                                
 Field3,              -- EMPLOYEE LAST (Field3)     
 Field4,    -- EMPLOYEE FIRST   (Field4)                                                                  
 Field5,						-- WORK_STATE    (Field5)                                                              
 Field6,                        -- LEAVE_ID     (Field6)                                              
 Field7,             -- LEAVE_TYPE   (Field7)                                                           
 Field8,                        -- LEAVE OF ABSENCE TYPE  (Field8)                                         
 Field9,                -- FIRST DAY OF LEAVE   (Field9)                                                                                     
 Field10,                    -- LESTIMATED LAST DATE OF LEAVE (Field10)                       
 Field11,                       -- LAST DAY WORKED   (Field11)     
 Field12,						-- CONFIRMED RTW DATE    (Field12)                                                          
 Field13,                -- STATUS     (Field13)                 
 Field14,                       -- REDUCED HOURS   (Field14) 
 Field15,              -- WORK RELATED INDICATOR   (Field15)
 Field20                        -- LEAVE CHANGE COUNT (Field20)                         
               
 )                                                                    
SELECT DISTINCT    
  @intJobID														-- mapJobID      
 ,@intJobRunLogID												-- mapJobRunLogID                                                           
 ,0																-- mapDirectionFlag     
 ,@intSystemID													-- mapSystemID                                                                                 
 ,@intClientID													-- mapClientID                  
 ,'D'															-- mapRecordType                                                       
 ,NULL															-- mapActionCode    
 ,NULL															-- mapErrorCode                                                                                                  
 ,CAST(L.EventID as Varchar) + '-' + CAST(L.PeriodID as Varchar)-- KeyField1                                       
 ,'USA-Pending Leave'											-- KeyField2                              
 ,'USA-Pending Leave'											-- KeyField3   
 ,null															-- ADD/CORRECT					(Field1)                          
 ,WS.EmployeeID	-- EMPLOYEE ID					(Field2)                                                  
 ,EMP.LastName													-- EMPLOYEE LAST				(Field3)
 ,EMP.FirstName													-- EMPLOYEE FIRST				(Field4)
 ,WS.WorkStateProvince											-- WORK_STATE					(Field5)
 ,L.EventID														-- LEAVE_ID 'CLAIMID'			(Field6)                                                                                                
 ,CASE
	WHEN L.PeriodTypeCode = 'RED' THEN 'R'
	WHEN L.PeriodTypeCode = 'FULL' THEN 'C'
	WHEN L.PeriodTypeCode = 'INT' THEN 'Error Out INT'
	ELSE '' 
 END				                							-- LEAVE_TYPE					(Field)                                                                                              
 
 ,CASE
	WHEN L.PeriodTypeCode = 'RED' THEN 'USA-Pending Leave'
	WHEN L.PeriodTypeCode = 'FULL' THEN 'USA-Pending Leave'
	WHEN L.PeriodTypeCode = 'INT' THEN 'ERROR I PEN '
	ELSE '' 
 END
 --,Convert(VarChar(10),Cast(Ev.BeginDate AS DATETIME),101)	    -- LEAVE OF ABSENCE TYPE		(Field7)       
 ,Convert(VarChar(10),Cast(L.BeginDate AS DATETIME),101)		-- FIRST DAY OF LEAVE			(Field8)                                                       
 ,Convert(VarChar(10),Cast(DateAdd(Day,6,L.BeginDate) AS DATETIME),101)-- ESTIMATED LAST DATE OF LEAVE	(Field9)              
 ,Convert(VarChar(10),Cast(EV.LastWorkDate AS DATETIME),101)	-- LAST DAY WORKED				(Field10)     
 ,CASE 
	WHEN EV.RTWDateTypeCode = 'C'
	THEN Convert(VarChar(10),Cast(EV.RTWDate AS DATETIME),101)	                                                                 
 END															-- CONFIRMED RTW DATE			(Field11)                                    
 
 ,CASE 
	WHEN EV.OpenLeaveIndicatorCode = 'O' THEN 'OPEN'
	ELSE 'CLOSED' 
 END															-- STATUS						(Field12)                           
 
 ,CASE	
	WHEN L.PeriodTypeCode = 'RED' 
		THEN  L.HoursPerWeekScheduledOffQuantity    
 	ELSE '0'    
 END				           									-- REDUCED HOURS				(Field13)                                                       
 
 ,CASE
	WHEN CTLS.LeaveStatus = 'Approved' 
	 AND CL.LongDescription like ('%WC%') THEN 'Y'
	ELSE 'N'
 END															-- WORK RELATED INDICATOR   	(Field14) 
 ,0		
                                                 
FROM DataIOFMLEvent Ev                         
 
 INNER JOIN DataIOFMLEmployee Emp              
	On Emp.mapJobID   = Ev.mapJobID      
	and emp.mapJobRunLogID = ev.mapJobRunLogID          
	And  Emp.PartyID   = Ev.EmployeePartyID                                                                    
 
 LEFT JOIN DataIOFMLRefReasonForLeave RFL                                               
	ON  RFL.ID    = Ev.ReasonForLeaveID   
	AND RFL.mapJobID  = ev.mapJobID      
	and rfl.mapJobRunLogID = ev.mapJobRunLogID                                                
 
 INNER JOIN #TmpFullLeave CTLS                     
	ON CTLS.EventID = Ev.EventID     
	AND CTLS.CurrentLeave = 1
 
 INNER JOIN DataIOFMLLeave L           
	ON L.mapJobID = Emp.mapJobID    
	and l.mapJobRunLogID = Emp.mapJobRunLogID                                                                       
	AND L.EventID = Ev.EventID                                                 
	AND L.PeriodID = CTLS.PeriodID
 
 --LEFT join DataIOFMLEventSTDClaim FS
	--ON FS.EventID = EV.EventID
 --   AND FS.mapJobID = EV.mapJobID
	--and fs.mapJobRunLogID = ev.mapJobRunLogID
 
 --INNER JOIN DataIOClaim C
	--ON C.mapJobID = FS.mapJobID	
	--and c.mapJobRunLogID = fs.mapJobRunLogID
	--AND FS.ClaimID = C.ClaimID
 
 Inner Join DataIOFMLRefLeaveClassification CL                                                                              
	ON CL.mapJobId = L.mapJobID       
	and cl.mapJobRunLogID = L.mapJobRunLogID                                        
	AND CL.ClassificationID = L.ClassificationID
 
 Inner Join DataIOFMLLeaveProtectionStatus LPPS                                           
  ON L.mapJobId = LPPS.mapJobId            
  and l.mapJobRunLogID = lpps.mapjobrunlogid                                                                
  AND L.EventID  = LPPS.EventID    
  AND L.PeriodID = LPPS.PeriodID                                                        
  AND LPPS.ProtectionStatusDescription = 'Pending'                                                            
  AND L.mapErrorCode Is Null                                                                                                   
  
 Left Outer Join DataIOFMLRefLeaveProtectionType LPT                                
  ON LPT.mapJobID = LPPS.mapJobId           
  and lpt.mapJobRunLogID = lpps.mapjobrunlogid                                                           
  AND LPT.ProtectionTypeID = LPPS.ProtectionTypeID
 
 LEFT JOIN DataIOTCSDemo TCSDemo
	On Emp.mapJobID = TCSDemo.mapJobId
	and emp.mapJobRunLogID = TCSDemo.mapJobRunLogID
	 AND Emp.TaxPayerID = TCSDemo.EmployeeTaxpayerID 	 
  
  LEFT JOIN #WorkStates WS
  ON WS.EmployeeTaxpayerID = EMP.TaxPayerID	 	 
                 
WHERE ev.mapJobID = @intJobID
	AND Ev.mapJobRunLogID = @intJobRunLogID                            
	AND ISNULL(Emp.TaxPayerID,'') != ''        
	AND CTLS.LeaveStatus = 'Pending'
	AND  L.PeriodTypeCode not in ('INT')
	--AND RFL.shortDescription not in ('PREGNANCY-RELATED')
		AND 1 = Case	
				WHEN RFL.shortDescription in ('NEWBORN/MOTHER') AND Not Exists (Select * From ArchiveDataIOGenericFMLAHistory ARC Where ARC.mapJobID = @intJobID and ARC.Field2 = WS.EmployeeID) THEN 1
				WHEN RFL.shortDescription not in ('NEWBORN/MOTHER','NEWBORN/PATERNITY') THEN 1 ELSE 0 END
	And LPT.ShortDescription not like 'ADA%'
	/*
	This code eliminates any pending leave that has paid/unpaid parental associated with it.
	*/
	And EV.EventID Not in (		
							Select LPPS.eventID
							 From DataIOFMLLeaveProtectionStatus LPPS
							  Inner Join DataIOFMLRefLeaveProtectionType LPT                                                           
								ON LPT.mapJobID = LPPS.mapJobId           
								AND lpt.mapJobRunLogID = lpps.mapjobrunlogid                                                           
								AND LPT.ProtectionTypeID = LPPS.ProtectionTypeID
								AND LPPS.ProtectionStatusDescription = 'Pending' 
							 Where 
								LPPS.mapJobID = @intJobID 
								AND LPT.ShortDescription IN ('Paid Parental-NG','Unpaid Parental - NG','Pd Parent New EE NG','NY DBL/PFL Combined','Paid Parental-Guild','Parental Ext-Guild','Parental Leave-Guild'))
 
	AND Not Exists (Select *          
		From #TmpFullLeave ETLS                                                            
		Where ETLS.EventID = L.EventID      
		AND ETLS.LeaveStatus = 'Approved'                      
		And ETLS.PeriodID < L.PeriodID)          
	AND Not Exists (Select EventID from #TmpSTDBeginDate where EventID = Ev.EventID and CurrentStatus = 'Approved' and PeriodTypeCode = 'Full')                              
	AND Not Exists (Select EventID from #TmpSTDFMLLastBeginDate where EventID = Ev.EventID and CurrentStatus = 'Approved') 
                                                                                
      
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                                                                                      
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                                                                      

/******************************************************************                                                    
Notes:
6.	If the Period classification is Military and the Protection is Paid Military Service Leave-Non-Guild 
	or Paid Military Service Leave - Guild Send Leave of Absence Type USA - Military 

7.	If the Period classification is Military and the Protection is Military Service Leave-Guild 
	or Military Leave -Non-Guild send Leave of Absence Type USA-Military Unpaid
                                       
*******************************************************************/                    
Set @varLogMsg = 'Leave of Absence Type Military Paid/UnPaid Guild/NonGuild'                  
                                                                                                                    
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
 Field1,                        -- ADD/CORRECT  (Field1)                      
 Field2,                        -- EMPLOYEE ID   (Field2)                                                                                                
 Field3,                        -- EMPLOYEE LAST (Field3)     
 Field4,  -- EMPLOYEE FIRST   (Field4)                                                                  
 Field5,						-- WORK_STATE    (Field5)  
 Field6,                   -- LEAVE_ID     (Field6)                                                                        
 Field7,                        -- LEAVE_TYPE   (Field7)   
 Field8,                        -- LEAVE OF ABSENCE TYPE  (Field8)                                         
 Field9, -- FIRST DAY OF LEAVE   (Field9)                          
 Field10,                       -- LESTIMATED LAST DATE OF LEAVE (Field10)       
 Field11,         -- LAST DAY WORKED   (Field11)                                
 Field12,						-- CONFIRMED RTW DATE    (Field12)   
 Field13,                       -- STATUS     (Field13)                
 Field14,                       -- REDUCED HOURS (Field14) 
 Field15,                       -- WORK RELATED INDICATOR   (Field15)
 Field20                     -- Leave Change Count (Field20)              
 )                    
SELECT DISTINCT                                       
  @intJobID														-- mapJobID                                   
 ,@intJobRunLogID												-- mapJobRunLogID                                                                      
 ,0																-- mapDirectionFlag               
 ,@intSystemID													-- mapSystemID  
 ,@intClientID													-- mapClientID                        
 ,'D'															-- mapRecordType                                                
 ,NULL															-- mapActionCode                  
 ,NULL															-- mapErrorCode                      
 ,CAST(L.EventID as Varchar) + '-' + CAST(L.PeriodID as Varchar)-- KeyField1                                       
 ,CASE
	WHEN LPT.LongDescription in ('Paid Military Service Leave - Non-Guild', 'Paid Military Service Leave - Guild') 
	THEN 'USA-Military' 
	WHEN LPT.LongDescription in ('Military Service Leave - Guild','Military Leave - Non-Guild') 
	THEN 'USA-Military Unpaid'
	ELSE 'UPDATE DESCRIPTIONS'
  END															-- KeyField2    
 ,CASE
	WHEN LPT.LongDescription in ('Paid Military Service Leave - Non-Guild', 'Paid Military Service Leave - Guild') 
	THEN 'USA-Military' 
	WHEN LPT.LongDescription in ('Military Service Leave - Guild','Military Leave - Non-Guild') 
	THEN 'USA-Military Unpaid'
	ELSE 'UPDATE DESCRIPTIONS'
  END															-- KeyField3      
 ,null --mapactioncode											-- ADD/CORRECT					(Field1)      
 ,WS.EmployeeID	-- EMPLOYEE ID					(Field2)                                                               
 ,EMP.LastName													-- EMPLOYEE LAST				(Field3)
 ,EMP.FirstName													-- EMPLOYEE FIRST				(Field4)
 ,WS.WorkStateProvince											-- WORK_STATE					(Field5)
 ,L.EventID 													-- LEAVE_ID						(Field6)       
 
 ,CASE
	WHEN L.PeriodTypeCode = 'RED' THEN 'R'
	WHEN L.PeriodTypeCode = 'FULL' THEN 'C'
	WHEN L.PeriodTypeCode = 'INT' THEN '10 Error Out INT'
	ELSE '10 ERROR (6)' 
 END				                							-- LEAVE_TYPE					(Field6)                                                         
 
 ,CASE
	WHEN LPT.LongDescription in ('Paid Military Service Leave - Non-Guild', 'Paid Military Service Leave - Guild') 
	THEN 'USA-Military' 
	WHEN LPT.LongDescription in ('Military Service Leave - Guild','Military Leave - Non-Guild') 
	THEN 'USA-Military Unpaid'
	ELSE 'UPDATE DESCRIPTIONS'
  END															-- LEAVE OF ABSENCE TYPE		(Field7)                                                                         
 ,Convert(VarChar(10),Cast(L.BeginDate AS DATETIME),101)		-- FIRST DAY OF LEAVE			(Field8)                                                      
 ,Convert(VarChar(10),Cast(L.EndDate AS DATETIME),101)         	-- ESTIMATED LAST DATE OF LEAVE	(Field9)                  
 ,Convert(VarChar(10),Cast(EV.LastWorkDate AS DATETIME),101)	-- LAST DAY WORKED				(Field10)                                                                                                 
 ,CASE 
	WHEN EV.RTWDateTypeCode = 'C'
	THEN Convert(VarChar(10),Cast(EV.RTWDate AS DATETIME),101)	                                    
 END															-- CONFIRMED RTW DATE			(Field11)                                               
 
 ,CASE 
 	WHEN EV.OpenLeaveIndicatorCode = 'O' THEN 'OPEN'
 	ELSE 'CLOSED' 
 END															-- STATUS						(Field12)                
 ,CASE	
	WHEN L.PeriodTypeCode = 'RED' 
		THEN  L.HoursPerWeekScheduledOffQuantity    
 	ELSE '0'  
 END				        									-- REDUCED HOURS				(Field13)
                                  
 ,CASE
	WHEN CTLS.LeaveStatus = 'Approved' 
	 AND CL.LongDescription like ('%WC%') THEN 'Y'
	ELSE 'N'
 END															-- WORK RELATED INDICATOR   	(Field14)   
 ,0

FROM DataIOFMLEvent Ev                                                     
 INNER JOIN DataIOFMLEmployee Emp             
  ON Emp.mapJobID   = Ev.mapJobID     
  and emp.mapJobRunLogID = ev.mapJobRunLogID                          
  AND  Emp.PartyID   = Ev.EmployeePartyID
  
 LEFT JOIN DataIOFMLEventSTDClaim C    
  ON C.ClaimID = EV.ClaimID                 
  and c.mapJobID = ev.mapJobID
  and c.mapJobRunLogID = ev.mapJobRunLogID      
 
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl                                            
  ON  Rfl.ID    = Ev.ReasonForLeaveID                                                                                          
  AND  Rfl.mapJobID  = ev.mapJobID
  and rfl.mapJobRunLogID = ev.mapJobRunLogID                                               
 
 INNER JOIN #TmpLeaveStatus CTLS                                  
  ON CTLS.EventID = Ev.EventID                                                                                       
  AND (CTLS.CurrentLeave = 1)-- or CTLS.previouslyReported = 0)               
 
 INNER JOIN DataIOFMLLeave L                                    
  ON L.mapJobID = Emp.mapJobID    
  and l.mapJobRunLogID = emp.mapJobRunLogID             
  AND L.EventID = Ev.EventID                    
  AND L.PeriodID = CTLS.PeriodID                                                                                      
 
 Inner Join DataIOFMLLeaveProtectionStatus LPPS      
  ON L.mapJobId = LPPS.mapJobId            
  and l.mapJobRunLogID = lpps.mapjobrunlogid                                                                
  AND L.EventID  = LPPS.EventID    
  AND L.PeriodID = LPPS.PeriodID                                                                                                
  AND LPPS.ProtectionStatusDescription = 'Approved'                                            
  AND L.mapErrorCode Is Null                                
 
 INNER JOIN #TmpLeaveClassification ETLS                                      
  ON ETLS.EventID = Ev.EventID                                                                                 
  AND ETLS.ClassificationID = L.ClassificationID                                                                     
  
 Left Outer Join DataIOFMLRefLeaveProtectionType LPT                                                           
  ON LPT.mapJobID = LPPS.mapJobId           
  and lpt.mapJobRunLogID = lpps.mapjobrunlogid                                                           
  AND LPT.ProtectionTypeID = LPPS.ProtectionTypeID                           
 
 Inner Join DataIOFMLRefLeaveClassification CL                                                                                            
  ON CL.mapJobId = Ev.mapJobId                
  and cl.mapJobRunLogID = ev.mapJobRunLogID        
  AND CL.ClassificationID = L.ClassificationID          
 
 LEFT Join DataIOTCSDemo TCSDemo
	ON Emp.mapJobID = TCSDemo.mapJobId
	and emp.mapJobRunLogID = tcsdemo.mapJobRunLogID
	AND Emp.TaxPayerID = TCSDemo.EmployeeTaxpayerID 
 
 LEFT JOIN #WorkStates WS
  ON WS.EmployeeTaxpayerID = EMP.TaxPayerID	 	               
 
 WHERE Ev.mapJobID = @intJobID   
	AND Ev.mapJobRunLogID = @intJobRunLogID
	AND ISNULL(Emp.TaxPayerID,'') != ''                          
	AND CTLS.LeaveStatus = 'Approved'                          
	AND CTLS.PeriodTypeCode NOT IN ('INT')
	--AND CL.longDescription like '%Corporate%' 
	AND LPT.LongDescription in ('Paid Military Service Leave-Non-Guild','Military Leave - Non-Guild','Paid Military Service Leave - Non-Guild','Paid Military Service Leave - Guild')
	     
                           
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/***********************************************************************************************                      
Notes 8-9 Intermittent classification of Corporate without STD 
and a range of protections for Paid/~Unpaid Guild/Non Guild  

8.	If the leave schedule type for the Period is Intermittent and the Classification is Corporate and the 
Protection name is Paid Parental Leave-Non Guild 
send Leave type of I and a Leave of Absence Type USA-FMLA:Intermittent Parental Leave

9.	  If the leave schedule type for the Period is Intermittent and the Classification is Corporate and the 
Protection name is San Francisco Paid Parental Leave Ordinance (SF PPLO) 
send Leave type of I and a Leave of Absence Type USA-FMLA:Intermittent Employer Paid State Family Leave
                                                                                                                                                         
                 
************************************************************************************************/                                                                                                        
		--Set @varLogMsg = 'Leave of Absence Type of USA-Guild Parental Leave'                                                      
                                                                                
                                                         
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
		-- Field2,                        -- EMPLOYEE ID   (Field2)                                                                                               
		-- Field3,                        -- EMPLOYEE LAST (Field3)    
		-- Field4, -- EMPLOYEE FIRST   (Field4)                                              
		-- Field5,						-- WORK_STATE   (Field5)           
		-- Field6,         -- LEAVE_ID     (Field6)                                                                                                
		-- Field7,                        -- LEAVE_TYPE   (Field7)                                             
		-- Field8,                        -- LEAVE OF ABSENCE TYPE  (Field8)                                         
		--Field9,                        -- FIRST DAY OF LEAVE   (Field9)                                                                          
		-- Field10,                       -- LESTIMATED LAST DATE OF LEAVE (Field10)                                                   
		-- Field11,                       -- LAST DAY WORKED   (Field11)              
                 
		-- Field12,						-- CONFIRMED RTW DATE    (Field12)                            
		-- Field13,                       -- STATUS     (Field13)  
		-- Field14,                -- REDUCED HOURS   (Field14) 
		-- Field15,                       -- WORK RELATED INDICATOR   (Field15)
		-- Field20  -- Leave Change Count (Field20)              
		-- )        
		--SELECT DISTINCT                                                
		--  @intJobID														-- mapJobID                                 
		-- ,@intJobRunLogID												-- mapJobRunLogID 
		-- ,0																-- mapDirectionFlag                                  
		--,@intSystemID													-- mapSystemID                           
		-- ,@intClientID													-- mapClientID                        
		-- ,'D'															-- mapRecordType                            
		-- ,NULL															-- mapActionCode 
		-- ,NULL															-- mapErrorCode                                                                                                  
		-- ,CAST(L.EventID as Varchar) + '-' + CAST(L.PeriodID as Varchar)-- KeyField1                                       
		-- ,'INT CORPORATE'												-- KeyField2                                                                                                  
		-- ,'INT CORPORATE'												-- KeyField3                                                                                              
		-- ,null															-- ADD/CORRECT					(Field1)  
		-- ,WS.EmployeeID	-- EMPLOYEE ID					(Field2)                                                      
		-- ,EMP.LastName													-- EMPLOYEE LAST				(Field3)
		-- ,EMP.FirstName													-- EMPLOYEE FIRST				(Field4)
		-- ,WS.WorkStateProvince								-- WORK_STATE					(Field5)
		-- ,L.EventID														-- LEAVE_ID						(Field6)                                                                                                
 
		-- ,CASE
		--	WHEN L.PeriodTypeCode = 'RED' THEN '8-9 Error Out'
		--	WHEN L.PeriodTypeCode = 'FULL' THEN '8-9 Error Out'
		--	WHEN L.PeriodTypeCode = 'INT' THEN 'I'
		--	ELSE '8-9 Error (6)'  
		-- END				             							-- LEAVE_TYPE					(Field6)                                                                                              
 
		-- ,CASE 
		-- 	WHEN LPT.ShortDescription = 'Pd Parent New EE NG' THEN 'USA-Intermittent Parental Leave'
		-- 	WHEN LPT.ShortDescription = 'SF PPLO' THEN 'USA-Intermittent Employer Paid State Family Leave'
		-- 	ELSE '8-9 Error (7)' 
		-- END		      												-- LEAVE OF ABSENCE TYPE		(Field7)                                                                        
		-- ,Convert(VarChar(10),Cast(L.BeginDate AS DATETIME),101)		-- FIRST DAY OF LEAVE			(Field8)                  
		-- ,Convert(VarChar(10),Cast(L.EndDate AS DATETIME),101)       	-- ESTIMATED LAST DATE OF LEAVE	(Field9)         
		-- ,Convert(VarChar(10),Cast(EV.LastWorkDate AS DATETIME),101)	-- LAST DAY WORKED				(Field10)                                 
		-- ,CASE 
		--	WHEN EV.RTWDateTypeCode = 'C'
		--	THEN Convert(VarChar(10),Cast(EV.RTWDate AS DATETIME),101)	         
		-- END															-- CONFIRMED RTW DATE			(Field11)                       
 
		-- ,CASE 
		--	WHEN EV.OpenLeaveIndicatorCode = 'O' THEN 'OPEN'
		-- 	ELSE 'CLOSED' 
		-- END															-- STATUS						(Field12)       
		--  ,CASE	
		--	WHEN L.PeriodTypeCode = 'RED' 
		--		THEN  L.HoursPerWeekScheduledOffQuantity  
		-- 	ELSE '0'    
		-- END				 											-- REDUCED HOURS				(Field13)
                                                                                             
		-- ,CASE
		--	WHEN CTLS.LeaveStatus = 'Approved' 
		--	 AND CL.LongDescription like ('%WC%') THEN 'Y'
		--	ELSE 'N'
		-- END															-- WORK RELATED INDICATOR   	(Field14)                                    
		-- ,0                   
		--FROM DataIOFMLEvent Ev      
		-- INNER JOIN DataIOFMLEmployee Emp       
		--  ON Emp.mapJobID   = Ev.mapJobID  
		--  and emp.mapJobRunLogID = ev.mapJobRunLogID 
		--  AND  Emp.PartyID   = Ev.EmployeePartyID
  
		-- LEFT JOIN DataIOFMLEventSTDClaim C            
		-- ON C.ClaimID = EV.ClaimID    
		--  and c.mapJobID = ev.mapJobID
		--  and c.mapJobRunLogID = ev.mapJobRunLogID                                                 
 
		-- LEFT JOIN DataIOFMLRefReasonForLeave Rfl                             
		--  ON  Rfl.ID = Ev.ReasonForLeaveID                              
		--  AND  Rfl.mapJobID  = ev.mapJobID
		--  and rfl.mapJobRunLogID = ev.mapJobRunLogID
 
		-- INNER JOIN #TmpLeaveStatusINT CTLS                                                                                               
		--  ON CTLS.EventID = Ev.EventID                                                                                                    
		--  AND (CTLS.CurrentLeave = 1 or CTLS.previouslyReported = 0)                                                                                                     
 
		-- INNER JOIN DataIOFMLLeave L                                                                                                    
		--  ON L.mapJobID = Emp.mapJobID     
		-- and l.mapJobRunLogID = emp.mapJobRunLogID                                                                                               
		--  AND L.EventID = Ev.EventID                                         
		--  AND L.PeriodID = CTLS.PeriodID                                                                                      
 
		-- Inner Join DataIOFMLLeaveProtectionStatus LPPS                                                                                                         
		--  ON L.mapJobId = LPPS.mapJobId    
		--  and l.mapJobRunLogID = lpps.mapjobrunlogid                                                                                       
		--  AND L.EventID  = LPPS.EventID                                                                          
		--  AND L.PeriodID = LPPS.PeriodID                            
		--  AND LPPS.ProtectionStatusDescription = 'Approved'           
		--  AND L.mapErrorCode Is Null                                                                                            
 
		-- INNER JOIN #TmpLeaveClassification ETLS                         
		--  ON ETLS.EventID = Ev.EventID                                                     
		--  AND ETLS.ClassificationID = L.ClassificationID                
  
		-- Left Outer Join DataIOFMLRefLeaveProtectionType LPT                  
		--  ON LPT.mapJobID = LPPS.mapJobId   
		--  and lpt.mapJobRunLogID = lpps.mapjobrunlogid                   
		--  AND LPT.ProtectionTypeID = LPPS.ProtectionTypeID                               
 
		-- Inner Join DataIOFMLRefLeaveClassification CL                   
		--  ON CL.mapJobId = Ev.mapJobId    
		--  and cl.mapJobRunLogID = ev.mapJobRunLogID                                  
		--  AND CL.ClassificationID = L.ClassificationID            
 
		-- LEFT Join DataIOTCSDemo TCSDemo
		--	ON Emp.mapJobID = TCSDemo.mapJobId
		--	and emp.mapJobRunLogID = tcsdemo.mapJobRunLogID
		--	AND Emp.TaxPayerID = TCSDemo.EmployeeTaxpayerID 

		-- LEFT JOIN #WorkStates WS
		--  ON WS.EmployeeTaxpayerID = EMP.TaxPayerID	 	               
 
		-- WHERE ev.mapJobID = @intJobID     
		--	AND Ev.mapJobRunLogID = @intJobRunLogID 
		--	AND ISNULL(Emp.TaxPayerID,'') != ''                                                                     
		--	AND CTLS.LeaveStatus = 'Approved'                                                        
		--	AND CTLS.PeriodTypeCode = 'INT'                      
		--	AND LPT.ShortDescription IN ('SF PPLO','Pd Parent New EE NG','Paid Parental-Guild','Parental Leave-Guild','Parental Ext-Guild','Paid Parental-NG','Unpaid Parental - NG')                                    
		--	AND CL.LongDescription like  ('%Corporate%')                                                
		--  --AND Not Exists (Select * From DataIOGenericFMLA FD2                                        
		-- --Where FD2.mapJobID = Ev.mapJobID                        
		--  --AND FD2.KeyField1 = CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar)                                                               
		--  --AND FD2.KeyField2 = 'LOA'           
  
		--  --AND FD2.KeyField3 != 'PEN')                                                                               
                                                                
     
		--Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		--Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/***********************************************************************************************                                                                                     
Notes 11-17. Full approved classification of Corporate without STD 
and a range of protections for Paid/Unpaid Guild/Non Guild                                                                          
    
************************************************************************************************/                                                                                                        
Set @varLogMsg = 'Leave of Absence Type Paid/Unpaid Guild/Non Guild'                                                      
                                        
                                            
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
 Field1,                        -- ADD/CORRECT  (Field1)                      
 Field2,                        -- EMPLOYEE ID   (Field2)                                                   
 Field3,                        -- EMPLOYEE LAST (Field3)     
 Field4,        -- EMPLOYEE FIRST   (Field4)                               
 Field5,						-- WORK_STATE    (Field5)                                                                      
 Field6,                        -- LEAVE_ID     (Field6)                                                               
 Field7,                        -- LEAVE_TYPE   (Field7)         
 Field8,                        -- LEAVE OF ABSENCE TYPE  (Field8)  
 Field9,                        -- FIRST DAY OF LEAVE   (Field9)                                                                 
 Field10,                       -- LESTIMATED LAST DATE OF LEAVE (Field10)  
 Field11,						-- LAST DAY WORKED   (Field11)                                     
                          
 Field12,						-- CONFIRMED RTW DATE    (Field12)                                            
Field13,                       -- STATUS     (Field13)                                                                      
 Field14,                       -- REDUCED HOURS   (Field14) 
 Field15,                       -- WORK RELATED INDICATOR   (Field15)
 Field20                        -- Leave Change Count (Field20)      
 )                                 
SELECT DISTINCT                                                     
  @intJobID														-- mapJobID                 
 ,@intJobRunLogID												-- mapJobRunLogID                       
 ,0																-- mapDirectionFlag                                                      
 ,@intSystemID													-- mapSystemID                           
 ,@intClientID													-- mapClientID                        
 ,'D'															-- mapRecordType                                         
 ,NULL															-- mapActionCode        
 ,NULL															-- mapErrorCode            
 ,CAST(L.EventID as Varchar) + '-' + CAST(L.PeriodID as Varchar)-- KeyField1                                       
 ,CASE 
 	WHEN LPT.ShortDescription in ('Paid Parental-Guild') THEN 'USA-Guild Parental Leave'
 	WHEN LPT.ShortDescription in ('Parental Leave-Guild','Parental Ext-Guild') THEN 'USA-Unpaid Guild Parental Leave'
	WHEN LPT.ShortDescription in ('Paid Parental-NG') THEN 'USA-Parental Leave' 
	WHEN LPT.ShortDescription in ('Pd Parent New EE NG') THEN 'USA-Parental Leave' 
	WHEN LPT.ShortDescription in ('Unpaid Parental - NG') THEN 'USA-Unpaid Parental Leave'	
	WHEN LPT.ShortDescription = 'SF PPLO' THEN 'USA-Employer Paid State Family Leave'
 	ELSE '11-17 ERROR (7)' 
 END															-- KeyField2             
 ,CASE 
 	WHEN LPT.ShortDescription in ('Paid Parental-Guild') THEN 'USA-Guild Parental Leave'
 	WHEN LPT.ShortDescription in ('Parental Leave-Guild','Parental Ext-Guild') THEN 'USA-Unpaid Guild Parental Leave'
	WHEN LPT.ShortDescription in ('Paid Parental-NG') THEN 'USA-Parental Leave' 
	WHEN LPT.ShortDescription in ('Pd Parent New EE NG') THEN 'USA-Parental Leave' 
	WHEN LPT.ShortDescription in ('Unpaid Parental - NG') THEN 'USA-Unpaid Parental Leave'	
	WHEN LPT.ShortDescription = 'SF PPLO' THEN 'USA-Employer Paid State Family Leave'
 	ELSE '11-17 ERROR (7)' 
END															-- KeyField3                                                                                               
 ,null															-- ADD/CORRECT					(Field1)               
 ,WS.EmployeeID	-- EMPLOYEE ID					(Field2)                                           
 ,EMP.LastName													-- EMPLOYEE LAST				(Field3)
 ,EMP.FirstName													-- EMPLOYEE FIRST				(Field4)
 ,WS.WorkStateProvince											-- WORK_STATE					(Field5)
 ,L.EventID														-- LEAVE_ID						(Field6)    
 
 ,CASE
	WHEN L.PeriodTypeCode = 'RED' THEN '11-15 Error Out'
	WHEN L.PeriodTypeCode = 'FULL' THEN 'C'
	WHEN L.PeriodTypeCode = 'INT' THEN 'I'
	ELSE '11-17 ERROR (6)' 
 END				                							-- LEAVE_TYPE					(Field6)                                
 
 ,CASE 
 	WHEN LPT.ShortDescription in ('Paid Parental-Guild') THEN 'USA-Guild Parental Leave'
 	WHEN LPT.ShortDescription in ('Parental Leave-Guild','Parental Ext-Guild') THEN 'USA-Unpaid Guild Parental Leave'
	WHEN LPT.ShortDescription in ('Paid Parental-NG') THEN 'USA-Parental Leave' 
	WHEN LPT.ShortDescription in ('Pd Parent New EE NG') THEN 'USA-Parental Leave' 
	WHEN LPT.ShortDescription in ('Unpaid Parental - NG') THEN 'USA-Unpaid Parental Leave'	
	WHEN LPT.ShortDescription = 'SF PPLO' THEN 'USA-Employer Paid State Family Leave'
 	ELSE '11-17 ERROR (7)' 
 END		      												-- LEAVE OF ABSENCE TYPE		(Field7)                        
 ,Convert(VarChar(10),Cast(L.BeginDate AS DATETIME),101)		-- FIRST DAY OF LEAVE			(Field8)                                                          
 ,Convert(VarChar(10),Cast(L.EndDate AS DATETIME),101)         	-- ESTIMATED LAST DATE OF LEAVE	(Field9)                                          
 ,Convert(VarChar(10),Cast(EV.LastWorkDate AS DATETIME),101)	-- LAST DAY WORKED				(Field10)                                                               
 ,CASE 
	WHEN EV.RTWDateTypeCode = 'C'
	THEN Convert(VarChar(10),Cast(EV.RTWDate AS DATETIME),101)	                                            
 END															-- CONFIRMED RTW DATE			(Field11)                                 
 
 ,CASE 
 	WHEN EV.OpenLeaveIndicatorCode = 'O' THEN 'OPEN'
 	ELSE 'CLOSED' 
 END															-- STATUS						(Field12)                  
 ,CASE	
	WHEN L.PeriodTypeCode = 'RED' 
		THEN  L.HoursPerWeekScheduledOffQuantity    
 	ELSE '0'    
 END				           									-- REDUCED HOURS				(Field13)
 
 ,CASE
	WHEN CTLS.LeaveStatus = 'Approved' 
	 AND CL.LongDescription like ('%WC%') THEN 'Y'
	ELSE 'N'
 END															-- WORK RELATED INDICATOR   	(Field14)                                  
 ,0                                                                            
FROM DataIOFMLEvent Ev        
 INNER JOIN DataIOFMLEmployee Emp                                                        
  ON Emp.mapJobID   = Ev.mapJobID  
  and emp.mapJobRunLogID = Ev.mapJobRunLogID                                                                               
  AND  Emp.PartyID   = Ev.EmployeePartyID
  
 LEFT JOIN DataIOFMLEventSTDClaim C            
  ON C.ClaimID = EV.ClaimID          
  and c.mapjobid = ev.mapJobID
  and c.mapJobRunLogID = ev.mapJobRunLogID                                                              
 
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl                   
  ON  Rfl.ID    = Ev.ReasonForLeaveID                                                                                                       
  AND  Rfl.mapJobID  = ev.mapJobID
  and rfl.mapJobRunLogID = ev.mapJobRunLogID      
 
 INNER JOIN #TmpLeaveStatus CTLS                                                                
  ON CTLS.EventID = Ev.EventID                                                           
  AND (CTLS.CurrentLeave = 1)-- or CTLS.previouslyReported = 0) 				---- uncommented this     01/07  
 
 INNER JOIN DataIOFMLLeave L                                                                                  
  ON L.mapJobID = Emp.mapJobID         
  and l.mapJobRunLogID = Emp.mapJobRunLogID                                                                 
  AND L.EventID = Ev.EventID   
  AND L.PeriodID = CTLS.PeriodID                                            
 
 Inner Join DataIOFMLLeaveProtectionStatus LPPS                                 
  ON L.mapJobId = LPPS.mapJobId            
  and l.mapjobrunlogid = lpps.mapjobrunlogid                             
  AND L.EventID  = LPPS.EventID                           
  AND L.PeriodID = LPPS.PeriodID                                                                                                
  AND LPPS.ProtectionStatusDescription like 'Approved%'                      
  AND L.mapErrorCode Is Null                        
 
 INNER JOIN #TmpLeaveClassification ETLS                                  
  ON ETLS.EventID = Ev.EventID                                      
  AND ETLS.ClassificationID = L.ClassificationID                                                                     
  
 Left Outer Join DataIOFMLRefLeaveProtectionType LPT  
  ON LPT.mapJobID = LPPS.mapJobId     
  and lpt.mapJobRunLogID = lpps.mapjobrunlogid      
  AND LPT.ProtectionTypeID = LPPS.ProtectionTypeID          
 
 Inner Join DataIOFMLRefLeaveClassification CL        
  ON CL.mapJobId = Ev.mapJobId                
  and cl.mapJobRunLogID = ev.mapJobRunLogID     
  AND CL.ClassificationID = L.ClassificationID                                                          
 
 LEFT Join DataIOTCSDemo TCSDemo
	ON Emp.mapJobID = TCSDemo.mapJobId
	and emp.mapJobRunLogID = tcsdemo.mapJobRunLogID
	AND Emp.TaxPayerID = TCSDemo.EmployeeTaxpayerID 

 LEFT JOIN #WorkStates WS
  ON WS.EmployeeTaxpayerID = EMP.TaxPayerID	 
                 
 WHERE Ev.mapJobID = @intJobID
    AND Ev.mapJobRunLogID = @intJobRunLogID
	AND ISNULL(Emp.TaxPayerID,'') != ''            
	AND CTLS.LeaveStatus = 'Approved'                                       
	AND CTLS.PeriodTypeCode in ('FULL')                                                 
	AND LPT.ShortDescription IN ('Paid Parental-Guild','Parental Leave-Guild','Paid Parental-NG','Unpaid Parental - NG','SF PPLO','Pd Parent New EE NG','Parental Ext-Guild')                                    
	AND CL.LongDescription like  ('%Corporate%') 
	AND CL.LongDescription NOT like ('%STD%')         
      
/***********************************************************************************************              
Notes 11-17. Full approved classification of Corporate without STD 
and a range of protections for Paid/Unpaid Guild/Non Guild                                        
    
************************************************************************************************/                                                                                                        
Set @varLogMsg = 'Leave of Absence Type Paid/Unpaid Guild/Non Guild'                                                      

                                            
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
 Field1,                        -- ADD/CORRECT  (Field1)                      
 Field2,                        -- EMPLOYEE ID   (Field2)                                                   
 Field3,                        -- EMPLOYEE LAST (Field3)     
 Field4,        -- EMPLOYEE FIRST   (Field4)                               
 Field5,						-- WORK_STATE    (Field5)                                                                      
 Field6,                        -- LEAVE_ID     (Field6)                 
 Field7,                        -- LEAVE_TYPE   (Field7)         
 Field8,                        -- LEAVE OF ABSENCE TYPE  (Field8)  
 Field9,                        -- FIRST DAY OF LEAVE   (Field9)                                                                 
 Field10,                       -- LESTIMATED LAST DATE OF LEAVE (Field10)             
 Field11,						-- LAST DAY WORKED   (Field11)                                     
                          
 Field12,						-- CONFIRMED RTW DATE    (Field12)                       
Field13,                       -- STATUS     (Field13)                                                                      
 Field14,                       -- REDUCED HOURS   (Field14) 
 Field15,                       -- WORK RELATED INDICATOR   (Field15)
 Field20                        -- Leave Change Count (Field20)              
 )                                                                          
SELECT DISTINCT                                                     
  @intJobID														-- mapJobID                 
 ,@intJobRunLogID												-- mapJobRunLogID        
 ,0																-- mapDirectionFlag                                                      
 ,@intSystemID													-- mapSystemID                                                                                 
 ,@intClientID													-- mapClientID                        
 ,'D'															-- mapRecordType      
 ,NULL															-- mapActionCode        
 ,NULL															-- mapErrorCode                                                              
 ,CAST(L.EventID as Varchar) + '-' + CAST(L.PeriodID as Varchar)-- KeyField1                                       
 ,CASE 
 	WHEN LPT.ShortDescription = 'SF PPLO' THEN 'USA-Intermittent Employer Paid State Family Leave'
 	ELSE 'USA-Intermittent Parental Leave' 
 END															-- KeyField2             
 ,CASE 
 	WHEN LPT.ShortDescription = 'SF PPLO' THEN 'USA-Intermittent Employer Paid State Family Leave'
 	ELSE 'USA-Intermittent Parental Leave' 
 END														-- KeyField3      
 ,null															-- ADD/CORRECT					(Field1)               
 ,WS.EmployeeID	-- EMPLOYEE ID					(Field2)                                           
 ,EMP.LastName													-- EMPLOYEE LAST				(Field3)
 ,EMP.FirstName													-- EMPLOYEE FIRST				(Field4)
 ,WS.WorkStateProvince											-- WORK_STATE					(Field5)
 ,L.EventID														-- LEAVE_ID						(Field6)    
 
 ,CASE
	WHEN L.PeriodTypeCode = 'RED' THEN '11-15 Error Out'
	WHEN L.PeriodTypeCode = 'FULL' THEN 'C'
	WHEN L.PeriodTypeCode = 'INT' THEN 'I'
	ELSE '11-17 ERROR (6)' 
 END				                							-- LEAVE_TYPE					(Field6)                                
 
 ,CASE 
 	WHEN LPT.ShortDescription = 'SF PPLO' THEN 'USA-Intermittent Employer Paid State Family Leave'
 	ELSE 'USA-Intermittent Parental Leave' 
 END		      												-- LEAVE OF ABSENCE TYPE		(Field7)                        
 ,Convert(VarChar(10),Cast(L.BeginDate AS DATETIME),101)		-- FIRST DAY OF LEAVE			(Field8)                                                          
 ,Convert(VarChar(10),Cast(L.EndDate AS DATETIME),101)         	-- ESTIMATED LAST DATE OF LEAVE	(Field9)                                          
 ,Convert(VarChar(10),Cast(EV.LastWorkDate AS DATETIME),101)	-- LAST DAY WORKED				(Field10)                                                                                         
 ,CASE 
	WHEN EV.RTWDateTypeCode = 'C'
	THEN Convert(VarChar(10),Cast(EV.RTWDate AS DATETIME),101)	                                            
 END															-- CONFIRMED RTW DATE			(Field11)                                 
 
 ,CASE 
 	WHEN EV.OpenLeaveIndicatorCode = 'O' THEN 'OPEN'
 	ELSE 'CLOSED' 
 END															-- STATUS						(Field12)                  
 ,CASE	
	WHEN L.PeriodTypeCode = 'RED' 
		THEN  L.HoursPerWeekScheduledOffQuantity    
 	ELSE '0'    
 END				           									-- REDUCED HOURS				(Field13)
 
 ,CASE
	WHEN CTLS.LeaveStatus = 'Approved' 
	 AND CL.LongDescription like ('%WC%') THEN 'Y'
	ELSE 'N'
 END															-- WORK RELATED INDICATOR   	(Field14)                                                                                                  
 ,0                                                                                  
FROM DataIOFMLEvent Ev        
 INNER JOIN DataIOFMLEmployee Emp                           
  ON Emp.mapJobID   = Ev.mapJobID  
  and emp.mapJobRunLogID = Ev.mapJobRunLogID                                                                               
  AND  Emp.PartyID   = Ev.EmployeePartyID
  
 LEFT JOIN DataIOFMLEventSTDClaim C            
  ON C.ClaimID = EV.ClaimID          
  and c.mapjobid = ev.mapJobID
  and c.mapJobRunLogID = ev.mapJobRunLogID                                                              
 
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl   
  ON  Rfl.ID    = Ev.ReasonForLeaveID                                                                                                       
  AND  Rfl.mapJobID  = ev.mapJobID
  and rfl.mapJobRunLogID = ev.mapJobRunLogID      
 
 INNER JOIN #TmpLeaveStatusInt CTLS                                                                
  ON CTLS.EventID = Ev.EventID                                                           
  AND (CTLS.CurrentLeave = 1) 				---- uncommented this     01/07  
 
 INNER JOIN DataIOFMLLeave L                                                    
  ON L.mapJobID = Emp.mapJobID         
  and l.mapJobRunLogID = Emp.mapJobRunLogID                              
  AND L.EventID = Ev.EventID   
  AND L.PeriodID = CTLS.PeriodID                                            
 
 Inner Join DataIOFMLLeaveProtectionStatus LPPS               
  ON L.mapJobId = LPPS.mapJobId            
  and l.mapjobrunlogid = lpps.mapjobrunlogid                                      
  AND L.EventID  = LPPS.EventID          
  AND L.PeriodID = LPPS.PeriodID                                                                                   
  AND LPPS.ProtectionStatusDescription like 'Approved%'                      
  AND L.mapErrorCode Is Null                        
 
 INNER JOIN #TmpLeaveClassification ETLS                                  
  ON ETLS.EventID = Ev.EventID                                                                                       
  AND ETLS.ClassificationID = L.ClassificationID   
  
 Left Outer Join DataIOFMLRefLeaveProtectionType LPT  
  ON LPT.mapJobID = LPPS.mapJobId     
  and lpt.mapJobRunLogID = lpps.mapjobrunlogid      
  AND LPT.ProtectionTypeID = LPPS.ProtectionTypeID          
 
 Inner Join DataIOFMLRefLeaveClassification CL        
  ON CL.mapJobId = Ev.mapJobId                
  and cl.mapJobRunLogID = ev.mapJobRunLogID     
  AND CL.ClassificationID = L.ClassificationID                                                                                                 
 
 LEFT Join DataIOTCSDemo TCSDemo
	ON Emp.mapJobID = TCSDemo.mapJobId
	and emp.mapJobRunLogID = tcsdemo.mapJobRunLogID
	AND Emp.TaxPayerID = TCSDemo.EmployeeTaxpayerID 

 LEFT JOIN #WorkStates WS
  ON WS.EmployeeTaxpayerID = EMP.TaxPayerID	 
                 
 WHERE Ev.mapJobID = @intJobID
    AND Ev.mapJobRunLogID = @intJobRunLogID
	AND ISNULL(Emp.TaxPayerID,'') != ''            
	AND CTLS.LeaveStatus = 'Approved'                                       
	AND CTLS.PeriodTypeCode in ('INT')                                                 
	AND LPT.ShortDescription IN ('Paid Parental-Guild','Parental Leave-Guild','Paid Parental-NG','Unpaid Parental - NG','SF PPLO','Pd Parent New EE NG','Parental Ext-Guild')                                    
	AND CL.LongDescription like  ('%Corporate%') 
	AND CL.LongDescription NOT like ('%STD%')                                            
                                                                           
                         
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg         

/***********************************************************************************************                                       
Notes 10.	If the  Period classification is FMLA only and is not Intermittent send 
Leave of Absence Type USA-FMLA/DP              
************************************************************************************************/                                                                                                     
Set @varLogMsg = 'Leave of Absence Type USA-FMLA/DP '              
                                         
                                                       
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
Field1,                        -- ADD/CORRECT  (Field1)                      
 Field2,                        -- EMPLOYEE ID   (Field2)                                         
 Field3,                        -- EMPLOYEE LAST (Field3)     
 Field4,                    -- EMPLOYEE FIRST   (Field4)                                                                  
 Field5,						-- WORK_STATE    (Field5)                                       
 Field6,                        -- LEAVE_ID     (Field6)                                                                                                
 Field7,                        -- LEAVE_TYPE   (Field7)                                                                         
 Field8,                        -- LEAVE OF ABSENCE TYPE  (Field8)                                         
 Field9,                        -- FIRST DAY OF LEAVE   (Field9)                                   
 Field10,                       -- LESTIMATED LAST DATE OF LEAVE (Field10)                                      
 Field11,                       -- LAST DAY WORKED   (Field11)                
 Field12,						-- CONFIRMED RTW DATE    (Field12)                                                  
 Field13,                       -- STATUS     (Field13) 
 Field14,        -- REDUCED HOURS   (Field14) 
 Field15,                       -- WORK RELATED INDICATOR   (Field15)
 Field20         -- Leave Change Count (Field20)              
 )                  
SELECT DISTINCT                                   
  @intJobID														-- mapJobID                                   
 ,@intJobRunLogID												-- mapJobRunLogID                   
 ,0																-- mapDirectionFlag                       
 ,@intSystemID													-- mapSystemID                                      
 ,@intClientID													-- mapClientID                        
 ,'D'															-- mapRecordType                                                   
 ,NULL															-- mapActionCode                                                                                                  
 ,NULL															-- mapErrorCode       
 ,CAST(L.EventID as Varchar) + '-' + CAST(L.PeriodID as Varchar)-- KeyField1                                       
 ,'USA-FMLA/DP'													-- KeyField2                                  
 ,'USA-FMLA/DP'													-- KeyField3                                                                                               
 ,null															-- ADD/CORRECT					(Field1)                                   
,WS.EmployeeID	-- EMPLOYEE ID					(Field2)                                
 ,EMP.LastName													-- EMPLOYEE LAST				(Field3)
 ,EMP.FirstName													-- EMPLOYEE FIRST				(Field4)
 ,WS.WorkStateProvince											-- WORK_STATE					(Field5)
 ,L.EventID														-- LEAVE_ID						(Field6)       
 
 ,CASE
	WHEN L.PeriodTypeCode = 'RED' THEN 'R'
	WHEN L.PeriodTypeCode = 'FULL' THEN 'C'
	WHEN L.PeriodTypeCode = 'INT' THEN '10 Error Out INT'
	ELSE '10 ERROR (6)' 
 END				                							-- LEAVE_TYPE					(Field7)                                                   
 
 ,'USA-FMLA/DP' 												-- LEAVE OF ABSENCE TYPE		(Field8)                                                           
 ,Convert(VarChar(10),Cast(L.BeginDate AS DATETIME),101)		-- FIRST DAY OF LEAVE			(Field9)                             
 ,Convert(VarChar(10),Cast(L.EndDate AS DATETIME),101)         	-- ESTIMATED LAST DATE OF LEAVE	(Field10)                
 ,Convert(VarChar(10),Cast(EV.LastWorkDate AS DATETIME),101)	-- LAST DAY WORKED				(Field11)               
 ,CASE 
	WHEN EV.RTWDateTypeCode = 'C'
	THEN Convert(VarChar(10),Cast(EV.RTWDate AS DATETIME),101)	                                            
 END															-- CONFIRMED RTW DATE			(Field12)                                                
 
 ,CASE 
 	WHEN EV.OpenLeaveIndicatorCode = 'O' THEN 'OPEN'
 	ELSE 'CLOSED' 
 END															-- STATUS						(Field13)                                                                           
 ,CASE	
	WHEN L.PeriodTypeCode = 'RED' 
		THEN  L.HoursPerWeekScheduledOffQuantity  
 	ELSE '0'    
 END				           									-- REDUCED HOURS				(Field14)
                      
 ,CASE
	WHEN CTLS.LeaveStatus = 'Approved' 
	 AND CL.LongDescription like ('%WC%') THEN 'Y'
	ELSE 'N'
 END															-- WORK RELATED INDICATOR   	(Field15)         
 ,0
                                                                         
FROM DataIOFMLEvent Ev                                                                  
 INNER JOIN DataIOFMLEmployee Emp          
  ON Emp.mapJobID   = Ev.mapJobID     
  and emp.mapJobRunLogID = ev.mapJobRunLogID 
  AND  Emp.PartyID   = Ev.EmployeePartyID
  
 LEFT JOIN DataIOFMLEventSTDClaim C      
  ON C.ClaimID = EV.ClaimID                 
  and c.mapJobID = ev.mapJobID
  and c.mapJobRunLogID = ev.mapJobRunLogID  
 
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl                                                                                                      
  ON  Rfl.ID    = Ev.ReasonForLeaveID                                                                                                       
  AND  Rfl.mapJobID  = ev.mapJobID
  and rfl.mapJobRunLogID = ev.mapJobRunLogID                                                                                       
 
  LEFT JOIN #TmpLeaveStatus CTLS                                  
  ON CTLS.EventID = Ev.EventID                   
  --AND (CTLS.CurrentLeave = 1 or CTLS.previouslyReported = 0) 
  
 LEFT JOIN #TmpIntLeaveStatus TILS                                                                                                    
  ON TILS.EventID = Ev.EventID                         
  AND TILS.CurrentLeave = 1
 
 INNER JOIN DataIOFMLLeave L                                    
  ON L.mapJobID = Emp.mapJobID    
  and l.mapJobRunLogID = emp.mapJobRunLogID                                       
  AND L.EventID = Ev.EventID                                         
  AND (L.PeriodID = CTLS.PeriodID or L.PeriodID = TILS.PeriodID)                                                 
 
 Inner Join DataIOFMLLeaveProtectionStatus LPPS                                                        
  ON L.mapJobId = LPPS.mapJobId            
  and l.mapJobRunLogID = lpps.mapjobrunlogid                                                                
  AND L.EventID  = LPPS.EventID    
  AND L.PeriodID = LPPS.PeriodID                   
  AND LPPS.ProtectionStatusDescription = 'Approved'                                        
  AND L.mapErrorCode Is Null                                                                                                    
 
 INNER JOIN #TmpLeaveClassification ETLS     
  ON ETLS.EventID = Ev.EventID                    
  AND ETLS.ClassificationID = L.ClassificationID                                
  
 Left Outer Join DataIOFMLRefLeaveProtectionType LPT     
  ON LPT.mapJobID = LPPS.mapJobId           
  and lpt.mapJobRunLogID = lpps.mapjobrunlogid                                              
  AND LPT.ProtectionTypeID = LPPS.ProtectionTypeID                                           
 
 Inner Join DataIOFMLRefLeaveClassification CL            
  ON CL.mapJobId = Ev.mapJobId                
  and cl.mapJobRunLogID = ev.mapJobRunLogID                                
  AND CL.ClassificationID = L.ClassificationID          
 
 LEFT Join DataIOTCSDemo TCSDemo
	ON Emp.mapJobID = TCSDemo.mapJobId
	and emp.mapJobRunLogID = tcsdemo.mapJobRunLogID
	AND Emp.TaxPayerID = TCSDemo.EmployeeTaxpayerID 
 
 LEFT JOIN #WorkStates WS
  ON WS.EmployeeTaxpayerID = EMP.TaxPayerID	 	               
 
 WHERE Ev.mapJobID = @intJobID                                    
	AND Ev.mapJobRunLogID = @intJobRunLogID
	AND ISNULL(Emp.TaxPayerID,'') != ''                                                                                        
	AND (CTLS.LeaveStatus = 'Approved' or TILS.LeaveStatus = 'Approved')
	AND CTLS.PeriodTypeCode NOT IN ('INT')
	AND CL.LongDescription IN ('FMLA','FMLA/STATE','WC/FMLA')                                                   
	AND Not Exists (Select * From DataIOGenericFMLA FD2      
    Where FD2.mapJobID = Ev.mapJobID                    
    AND FD2.KeyField1 = CAST(L.EventID as Varchar) + '-' + CAST(L.PeriodID as Varchar)                                               
    AND FD2.KeyField2 in ('USA-Guild Parental Leave','USA-Unpaid Guild Parental Leave','USA-Parental','USA-Unpaid Paren
tal Leave','USA-Short Term Disability')) 			                       
                                                    
                           
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/***********************************************************************************************                    
Notes 19.	If an approved leave period has a classification of Corporate and a protection of 
	Domestic Partner Family and Medical Leave send a Leave of Absence Type of USA-FMLA/DP 
************************************************************************************************/                                       
Set @varLogMsg = 'Leave of Absence Type USA-FMLA/DP '                     
                    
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
 Field1,                        -- ADD/CORRECT  (Field1)                      
 Field2,						-- EMPLOYEE ID   (Field2) 
 Field3,                        -- EMPLOYEE LAST (Field3)     
 Field4,                        -- EMPLOYEE FIRST   (Field4)                                           
 Field5,						-- WORK_STATE    (Field5)                                                        
 Field6,                        -- LEAVE_ID     (Field6)     
 Field7,                        -- LEAVE_TYPE   (Field7)                                                                         
 Field8,                        -- LEAVE OF ABSENCE TYPE  (Field8)                                         
 Field9,     -- FIRST DAY OF LEAVE   (Field9)                             
 Field10,                       -- LESTIMATED LAST DATE OF LEAVE (Field10)                                        
 Field11,                       -- LAST DAY WORKED   (Field11)                                                                  
 Field12,						-- CONFIRMED RTW DATE    (Field12)                                                 
 Field13,                       -- STATUS     (Field13)                                                
 Field14,               -- REDUCED HOURS   (Field14) 
 Field15,                -- WORK RELATED INDICATOR   (Field15)
 Field20                        -- Leave Change Count (Field20)              
 )                                           
SELECT DISTINCT                                                         
  @intJobID														-- mapJobID                                   
,@intJobRunLogID												-- mapJobRunLogID                                    
 ,0																-- mapDirectionFlag                                                        
 ,@intSystemID													-- mapSystemID                     
 ,@intClientID													-- mapClientID                        
 ,'D'															-- mapRecordType                                  
 ,NULL															-- mapActionCode                               
 ,NULL															-- mapErrorCode                                         
 ,CAST(L.EventID as Varchar) + '-' + CAST(L.PeriodID as Varchar)-- KeyField1                                       
 ,'USA-FMLA/DP'													-- KeyField2                                   
 ,'USA-FMLA/DP'													-- KeyField3                                                                                               
 ,null															-- ADD/CORRECT					(Field1)        
 ,WS.EmployeeID	-- EMPLOYEE ID					(Field2)                                                               
 ,EMP.LastName													-- EMPLOYEE LAST				(Field3)
 ,EMP.FirstName													-- EMPLOYEE FIRST				(Field4)
 ,WS.WorkStateProvince											-- WORK_STATE					(Field4)
 ,L.EventID														-- LEAVE_ID						(Field5)       
 
 ,CASE
	WHEN L.PeriodTypeCode = 'RED' THEN 'R'
	WHEN L.PeriodTypeCode = 'FULL' THEN 'C'
	WHEN L.PeriodTypeCode = 'INT' THEN '10 Error Out INT'
	ELSE '10 ERROR (6)' 
 END				                							-- LEAVE_TYPE					(Field6)                                                                          
 
 ,'USA-FMLA/DP'    												-- LEAVE OF ABSENCE TYPE		(Field7)                                                                         
 ,Convert(VarChar(10),Cast(L.BeginDate AS DATETIME),101)		-- FIRST DAY OF LEAVE			(Field8)                                                                                              
 ,Convert(VarChar(10),Cast(L.EndDate AS DATETIME),101)         	-- ESTIMATED LAST DATE OF LEAVE	(Field9)                                                 
 ,Convert(VarChar(10),Cast(EV.LastWorkDate AS DATETIME),101)	-- LAST DAY WORKED				(Field10)                                                                                                 
 ,CASE 
	WHEN EV.RTWDateTypeCode = 'C'
	THEN Convert(VarChar(10),Cast(EV.RTWDate AS DATETIME),101)	          
 END															-- CONFIRMED RTW DATE			(Field11)                 
 
 ,CASE 
 	WHEN EV.OpenLeaveIndicatorCode = 'O' THEN 'OPEN'
 	ELSE 'CLOSED' 
 END															-- STATUS						(Field12)                                                          
 ,CASE	
	WHEN L.PeriodTypeCode = 'RED' 
		THEN  L.HoursPerWeekScheduledOffQuantity    
 	ELSE '0'    
 END				           									-- REDUCED HOURS				(Field13)
                     
 ,CASE
	WHEN CTLS.LeaveStatus = 'Approved' 
	 AND CL.LongDescription like ('%WC%') THEN 'Y'
	ELSE 'N'
 END															-- WORK RELATED INDICATOR   	(Field14)         
 ,0
    
FROM DataIOFMLEvent Ev                                     
 INNER JOIN DataIOFMLEmployee Emp       
  ON Emp.mapJobID   = Ev.mapJobID     
  and emp.mapJobRunLogID = ev.mapJobRunLogID                                                          
  AND Emp.PartyID   = Ev.EmployeePartyID
  
 LEFT JOIN DataIOFMLEventSTDClaim C            
  ON C.ClaimID = EV.ClaimID                 
  and c.mapJobID = ev.mapJobID
  and c.mapJobRunLogID = ev.mapJobRunLogID                                                                                      
 
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl            
  ON  Rfl.ID    = Ev.ReasonForLeaveID                                                  
  AND  Rfl.mapJobID  = ev.mapJobID
  and rfl.mapJobRunLogID = ev.mapJobRunLogID                                    
 
 INNER JOIN #TmpLeaveStatus CTLS                        
  ON CTLS.EventID = Ev.EventID              
  --AND (CTLS.CurrentLeave = 1 or CTLS.previouslyReported = 0)                                                             
 
INNER JOIN DataIOFMLLeave L            
  ON L.mapJobID = Emp.mapJobID   
  and l.mapJobRunLogID = emp.mapJobRunLogID                                                                   
  AND L.EventID = Ev.EventID              
  AND L.PeriodID = CTLS.PeriodID                                                                                      
 
 Inner Join DataIOFMLLeaveProtectionStatus LPPS                                                            
  ON L.mapJobId = LPPS.mapJobId            
  and l.mapJobRunLogID = lpps.mapjobrunlogid         
  AND L.EventID = LPPS.EventID                 
  AND L.PeriodID = LPPS.PeriodID                                                                               
  AND LPPS.ProtectionStatusDescription = 'Approved' 
  AND L.mapErrorCode Is Null                                       
 
 INNER JOIN #TmpLeaveClassification ETLS                                      
  ON ETLS.EventID = Ev.EventID                                               
  AND ETLS.ClassificationID = L.ClassificationID                                                                     
  
 Left Outer Join DataIOFMLRefLeaveProtectionType LPT                                       
  ON LPT.mapJobID = LPPS.mapJobId           
  and lpt.mapJobRunLogID = lpps.mapjobrunlogid                                                           
  AND LPT.ProtectionTypeID = LPPS.ProtectionTypeID                                                                                          
 
 Inner Join DataIOFMLRefLeaveClassification CL                                                    
  ON CL.mapJobId = Ev.mapJobId                
  and cl.mapJobRunLogID = ev.mapJobRunLogID                            
  AND CL.ClassificationID = L.ClassificationID          
 
 LEFT Join DataIOTCSDemo TCSDemo
	ON Emp.mapJobID = TCSDemo.mapJobId
	and emp.mapJobRunLogID = tcsdemo.mapJobRunLogID
	AND Emp.TaxPayerID = TCSDemo.EmployeeTaxpayerID 
 
 LEFT JOIN #WorkStates WS
  ON WS.EmployeeTaxpayerID = EMP.TaxPayerID	 	               
 
 WHERE Ev.mapJobID = @intJobID   
	AND Ev.mapJobRunLogID = @intJobRunLogID
	AND ISNULL(Emp.TaxPayerID,'') != ''                
	AND CTLS.LeaveStatus = 'Approved'                                   
	AND CTLS.PeriodTypeCode NOT IN ('INT')
	AND CL.longdescription in ('%Corporate%') 
	AND LPT.Longdescription like ('%Domestic Partner%')                                                  
	AND Not Exists (Select * From DataIOGenericFMLA FD2                                        
    Where FD2.mapJobID = Ev.mapJobID               
    AND FD2.KeyField1 = CAST(L.EventID as Varchar) + CAST(L.PeriodID as Varchar)                                                    
    AND FD2.KeyField2 in ('USA-Guild Parental Leave','USA-Unpaid Guild Parental Leave','USA-Parental','USA-Unpaid Parental Leave','USA-Short Term Disability'))                                                                                               






                      
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                     
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/***********************************************************************************************                                                
Notes 18.	If an approved leave period has a classification of Corporate alone and a Protection 
of Personal Leave - Non-Guild send a Leave of Absence Type of USA-Personal Leave
			If an approved leave period has a classification of Corporate alone and a Protection 
of Personal Leave - Non-Guild or Personal Leave Guild send a Leave of Absence Type of USA-Personal Leave                                                                    
************************************************************************************************/                                           
Set @varLogMsg = 'USA-Personal Leave'             
                    
         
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
 Field1,                 -- ADD/CORRECT  (Field1)                      
 Field2,                        -- EMPLOYEE ID   (Field2)           
 Field3,                        -- EMPLOYEE LAST (Field3)     
 Field4,                        -- EMPLOYEE FIRST   (Field4)                
 Field5,						-- WORK_STATE    (Field5)                                                    
 Field6,                        -- LEAVE_ID     (Field6)                                                                                                
 Field7,                        -- LEAVE_TYPE   (Field7)         
 Field8,                        -- LEAVE OF ABSENCE TYPE  (Field8)                                         
 Field9,						-- FIRST DAY OF LEAVE   (Field9)                                                                                                
 Field10,                       -- LESTIMATED LAST DATE OF LEAVE (Field10)                                                                                                
 Field11,                       -- LAST DAY WORKED   (Field11)                                                                  
 Field12,						-- CONFIRMED RTW DATE    (Field12)                  
  
 Field13,                       -- STATUS     (Field13)                                                                                                
 Field14,                       -- REDUCED HOURS   (Field14) 
 Field15,                       -- WORK RELATED INDICATOR   (Field15)
 Field20                        -- Leave Change Count (Field20)             
 )                                                            
SELECT DISTINCT                     
  @intJobID														-- mapJobID                 
 ,@intJobRunLogID												-- mapJobRunLogID                                                                               
 ,0																-- mapDirectionFlag                               
 ,@intSystemID													-- mapSystemID                                                               
 ,@intClientID													-- mapClientID                   
 ,'D'															-- mapRecordType 
 ,NULL															-- mapActionCode                                                                                  
 ,NULL															-- mapErrorCode                                                       
 ,CAST(L.EventID as Varchar) + '-' + CAST(L.PeriodID as Varchar)-- KeyField1
  
 ,CASE
	WHEN LPT.ShortDescription IN ('Personal Non-Guild','Personal Leave Guild')	THEN 'USA-Personal Leave'	
	WHEN LPT.ShortDescription IN ('Sabbatical Leave')	THEN 'USA-Sabbatical/Educational'	
  END															-- KeyField2
               
 ,CASE
	WHEN LPT.ShortDescription IN ('Personal Non-Guild','Personal Leave Guild')	THEN 'USA-Personal Leave'	
	WHEN LPT.ShortDescription IN ('Sabbatical Leave')	THEN 'USA-Sabbatical/Educational'	
  END															-- KeyField3
                                                
 ,null															-- ADD/CORRECT					(Field1)                                                                                               
 ,WS.EmployeeID	-- EMPLOYEE ID					(Field2)                                                                     
 ,EMP.LastName													-- EMPLOYEE LAST				(Field3)
 ,EMP.FirstName													-- EMPLOYEE FIRST				(Field4)
 ,WS.WorkStateProvince											-- WORK_STATE					(Field4)
 ,L.EventID														-- LEAVE_ID						(Field5)                                                   
 
 ,CASE
	WHEN L.PeriodTypeCode = 'RED' THEN '18 Error Out'
	WHEN L.PeriodTypeCode = 'FULL' THEN 'C'
	WHEN L.PeriodTypeCode = 'INT' THEN '18 Error Out INT'
	ELSE '18' 
 END				                							-- LEAVE_TYPE					(Field6)                                                                  
 
 ,CASE
	WHEN LPT.ShortDescription IN ('Personal Non-Guild','Personal Leave Guild')	THEN 'USA-Personal Leave'	
	WHEN LPT.ShortDescription IN ('Sabbatical Leave')	THEN 'USA-Sabbatical/Educational'	
  END															-- LEAVE OF ABSENCE TYPE		(Field7)
                                                                           
 ,Convert(VarChar(10),Cast(L.BeginDate AS DATETIME),101)		-- FIRST DAY OF LEAVE			(Field8)                                                  
 ,Convert(VarChar(10),Cast(L.EndDate AS DATETIME),101)         	-- ESTIMATED LAST DATE OF LEAVE	(Field9)                                                                                                
 ,Convert(VarChar(10),Cast(EV.LastWorkDate AS DATETIME),101)	-- LAST DAY WORKED				(Field10)                                        
 ,CASE 
	WHEN EV.RTWDateTypeCode = 'C'
	THEN Convert(VarChar(10),Cast(EV.RTWDate AS DATETIME),101)	                                                                 
 END															-- CONFIRMED RTW DATE			(Field11)                                           
 
 ,CASE 
 	WHEN EV.OpenLeaveIndicatorCode = 'O' THEN 'OPEN'
 	ELSE 'CLOSED' 
 END															-- STATUS						(Field12)                                                                                                
 ,CASE	
	WHEN L.PeriodTypeCode = 'RED' 
		THEN  L.HoursPerWeekScheduledOffQuantity    
 	ELSE '0'   
 END				           									-- REDUCED HOURS				(Field13)
 
 ,CASE
	WHEN CTLS.LeaveStatus = 'Approved' 
	 AND CL.LongDescription like ('%WC%') THEN 'Y'
	ELSE 'N'
 END															-- WORK RELATED INDICATOR   	(Field14)                                                                                                  
 ,0                    
FROM DataIOFMLEvent Ev     
 INNER JOIN DataIOFMLEmployee Emp                                                                 
  ON Emp.mapJobID   = Ev.mapJobID      
  and emp.mapJobRunLogID = Ev.mapJobRunLogID                     
  AND  Emp.PartyID   = Ev.EmployeePartyID
  
 left JOIN DataIOFMLEventSTDClaim C            
  ON C.ClaimID = EV.ClaimID          
  and c.mapjobid = ev.mapJobID
  and c.mapJobRunLogID = ev.mapJobRunLogID                      
 
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl   
ON  Rfl.ID    = Ev.ReasonForLeaveID     
  AND  Rfl.mapJobID  = ev.mapJobID
  and rfl.mapJobRunLogID = ev.mapJobRunLogID                                                 
 
 INNER JOIN #TmpLeaveStatus CTLS 
  ON CTLS.EventID = Ev.EventID      
  AND (CTLS.CurrentLeave = 1)-- or CTLS.previouslyReported = 0)                                             
 
 INNER JOIN DataIOFMLLeave L                                                                                                    
  ON L.mapJobID = Emp.mapJobID              
  and l.mapJobRunLogID = Emp.mapJobRunLogID                                     
  AND L.EventID = Ev.EventID                                         
  AND L.PeriodID = CTLS.PeriodID                                                                                      
 
 Inner Join DataIOFMLLeaveProtectionStatus LPPS                       
  ON L.mapJobId = LPPS.mapJobId            
  and l.mapjobrunlogid = lpps.mapjobrunlogid                                                                               
  AND L.EventID  = LPPS.EventID     
  AND L.PeriodID = LPPS.PeriodID                                                     
  AND LPPS.ProtectionStatusDescription = 'Approved'                                                            
  AND L.mapErrorCode Is Null                       
 
 INNER JOIN #TmpLeaveClassification ETLS                                  
  ON ETLS.EventID = Ev.EventID                              
  AND ETLS.ClassificationID = L.ClassificationID   
  
 Left Outer Join DataIOFMLRefLeaveProtectionType LPT                                                                                                      
  ON LPT.mapJobID = LPPS.mapJobId     
  and lpt.mapJobRunLogID = lpps.mapjobrunlogid  
  AND LPT.ProtectionTypeID = LPPS.ProtectionTypeID      
 
 Inner Join DataIOFMLRefLeaveClassification CL                
  ON CL.mapJobId = Ev.mapJobId                
  and cl.mapJobRunLogID = ev.mapJobRunLogID                                                         
  AND CL.ClassificationID = L.ClassificationID   
 
 LEFT Join DataIOTCSDemo TCSDemo
	ON Emp.mapJobID = TCSDemo.mapJobId
	and emp.mapJobRunLogID = tcsdemo.mapJobRunLogID
	AND Emp.TaxPayerID = TCSDemo.EmployeeTaxpayerID 

 LEFT JOIN #WorkStates WS
  ON WS.EmployeeTaxpayerID = EMP.TaxPayerID	 
                 
 WHERE Ev.mapJobID = @intJobID                                                                                            
	and Ev.mapJobRunLogID = @intJobRunLogID
	AND ISNULL(Emp.TaxPayerID,'') != ''                                     
	AND CTLS.LeaveStatus = 'Approved'                             
	AND CTLS.PeriodTypeCode = 'FULL'                                                 
	AND LPT.ShortDescription IN ('Personal Non-Guild','Sabbatical Leave','Personal Leave Guild')	                         
	AND CL.LongDescription in  ('Corporate')                                                                             
                                   
       
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/***************************************************************************************************                                                                                                                        
Notes: 24.	If a leave period is approved for a state protection only (not including the paid state 
protection for San Francisco Paid Parental Leave Ordinance (SF PPLO)) send a row with a leave absence
 type of USA-Unpaid Leave
****************************************************************************************************/   
Set @varLogMsg = '24: USA-Unpaid Leave'                                                      
                                                                                    
                         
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
 Field1,                     -- ADD/CORRECT  (Field1)                      
 Field2,                        -- EMPLOYEE ID   (Field2)                            
 Field3,                        -- EMPLOYEE LAST (Field3)     
 Field4,                        -- EMPLOYEE FIRST   (Field4)                                                                  
 Field5,						-- WORK_STATE    (Field5)                                                                              
 Field6,                        -- LEAVE_ID     (Field6)                                                           
 Field7, -- LEAVE_TYPE   (Field7)   
 Field8,                        -- LEAVE OF ABSENCE TYPE (Field8)                              
 Field9,						-- FIRST DAY OF LEAVE   (Field9)            
 Field10,                       -- LESTIMATED LAST DATE OF LEAVE (Field10)                                                                                                
 Field11,                       -- LAST DAY WORKED   (Field11)                                                                  
 Field12,						-- CONFIRMED RTW DATE    (Field12)                                                            
 Field13,                       -- STATUS     (Field13)                                        
 Field14,                       -- REDUCED HOURS  (Field14) 
 Field15,                       -- WORK RELATED INDICATOR   (Field15)
 Field20,                       -- Leave Change Count (Field20)              
 Field29                        -- Leave Change Rule (Field29) 
 )                    
SELECT DISTINCT                              
  @intJobID														-- mapJobID                 
 ,@intJobRunLogID												-- mapJobRunLogID                                                                                                  
 ,0																-- mapDirectionFlag                                                                            
 ,@intSystemID													-- mapSystemID                                                                                 
 ,@intClientID													-- mapClientID                        
 ,'D'															-- mapRecordType    
 ,NULL															-- mapActionCode        
 ,NULL															-- mapErrorCode                                                                                                  
 ,CAST(L.EventID as Varchar) + '-' + CAST(L.PeriodID as Varchar)-- KeyField1                                       
 ,'USA-Unpaid Leave'											-- KeyField2             
 ,'USA-Unpaid Leave'											-- KeyField3                                  
 ,null															-- ADD/CORRECT					(Field1)                                
 ,WS.EmployeeID	-- EMPLOYEE ID					(Field2)                                                                     
 ,EMP.LastName													-- EMPLOYEE LAST				(Field3)
 ,EMP.FirstName													-- EMPLOYEE FIRST				(Field4)    
 ,WS.WorkStateProvince											-- WORK_STATE					(Field4)
 ,L.EventID														-- LEAVE_ID						(Field5)                                                                                 
 
 ,CASE
	WHEN L.PeriodTypeCode = 'RED' THEN 'R'
	WHEN L.PeriodTypeCode = 'FULL' THEN 'C'
	WHEN L.PeriodTypeCode = 'INT' THEN '24 Error Out INT'
	ELSE '24' 
 END				                							-- LEAVE_TYPE					(Field6)      
 
 ,'USA-Unpaid Leave'											-- LEAVE OF ABSENCE TYPE		(Field7)       
 ,Convert(VarChar(10),Cast(L.BeginDate AS DATETIME),101)		-- FIRST DAY OF LEAVE			(Field8)          
 ,Convert(VarChar(10),Cast(L.EndDate AS DATETIME),101)  	-- ESTIMATED LAST DATE OF LEAVE	(Field9)                                   
 ,Convert(VarChar(10),Cast(EV.LastWorkDate AS DATETIME),101)	-- LAST DAY WORKED				(Field10)                                 
 ,CASE 
	WHEN EV.RTWDateTypeCode = 'C'
	THEN Convert(VarChar(10),Cast(EV.RTWDate AS DATETIME),101)	                                        
 END															-- CONFIRMED RTW DATE			(Field11)                                                                    
 
 ,CASE 
 	WHEN EV.OpenLeaveIndicatorCode = 'O' THEN 'OPEN'
 	ELSE 'CLOSED' 
END																-- STATUS						(Field12)                          
 ,CASE	
	WHEN L.PeriodTypeCode = 'RED' 
		THEN  L.HoursPerWeekScheduledOffQuantity    
 	ELSE '0'    
 END				           									-- REDUCED HOURS				(Field13)
 
 ,CASE
	WHEN CTLS.LeaveStatus = 'Approved' 
	 AND CL.LongDescription like ('%WC%') THEN 'Y'
	ELSE 'N'
 END															-- WORK RELATED INDICATOR   	(Field14)
 ,0              
 ,'24: USA-Unpaid Leave'										-- Leave Change Rule Field29
FROM DataIOFMLEvent Ev                                           
 INNER JOIN DataIOFMLEmployee Emp                  
  On Emp.mapJobID   = Ev.mapJobID                                                 
  And Emp.PartyID   = Ev.EmployeePartyID 
 
 INNER JOIN #TmpLeaveStatus CTLS                                                                                                
  on CTLS.EventID = Ev.EventID     
  AND CTLS.LeaveStatus in ('Denied', 'Approved')         
  AND CTLS.PeriodID = (SELECT MAX(CTLS2.PeriodID)                                                                                              
   FROM #TmpLeaveStatus CTLS2              
   Where CTLS2.EventID = Ev.EventID                      
    AND CTLS2.LeaveStatus in ('Denied', 'Approved'))  
 
 INNER JOIN DataIOFMLLeave L          
  ON L.mapJobID = Emp.mapJobID                                                                                
  AND L.EventID = Ev.EventID                                  
  AND L.PeriodID = CTLS.PeriodID     
 
 Inner Join DataIOFMLRefLeaveClassification CL                                                                                            
  ON CL.mapJobId = Ev.mapJobId                
  and cl.mapJobRunLogID = ev.mapJobRunLogID                                                         
  AND CL.ClassificationID = L.ClassificationID    
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl                    
  ON  Rfl.ID    = Ev.ReasonForLeaveID                                         
  AND  Rfl.mapJobID  = @intJobID                                          

 INNER JOIN #TmpFullLeave CFLS                                                      
  on CFLS.EventID = Ev.EventID                                                                                                
  AND CFLS.LeaveStatus in ('Denied', 'Approved')                                                                                              
 AND CFLS.CurrentLeave = 1    

  Inner Join DataIOFMLLeaveProtectionStatus LPPS                                                                                                 
  ON L.mapJobId = LPPS.mapJobId    
  and l.mapJobRunLogID = lpps.mapjobrunlogid                  
  AND L.EventID  = LPPS.EventID                                                                                
  AND L.PeriodID = LPPS.PeriodID                                     
  AND LPPS.ProtectionStatusDescription = 'Approved'           
  AND L.mapErrorCode Is Null 

 Left Outer Join DataIOFMLRefLeaveProtectionType LPT                  
  ON LPT.mapJobID = LPPS.mapJobId      
  and lpt.mapJobRunLogID = lpps.mapjobrunlogid     
  AND LPT.ProtectionTypeID = LPPS.ProtectionTypeID                                                                                          
 

 LEFT Join DataIOTCSDemo TCSDemo
	ON Emp.mapJobID = TCSDemo.mapJobId
	and emp.mapJobRunLogID = tcsdemo.mapJobRunLogID
	AND Emp.TaxPayerID = TCSDemo.EmployeeTaxpayerID 

 LEFT JOIN #WorkStates WS
  ON WS.EmployeeTaxpayerID = EMP.TaxPayerID	 

WHERE Emp.mapJobID = @intJobID
 AND Ev.mapJobRunLogID = @intJobRunLogID                                
 AND ISNULL(Emp.TaxPayerID,'') != ''                                 
 AND Ev.OpenLeaveIndicatorCode != 'C'                                                             
 AND Ev.RTWDateTypeCode != 'C'                                                  
 AND EV.RTWDate Is  Null
 AND CL.longdescription like 'State'                                                                                          
 AND L.PeriodTypeCode in ('FULL','RED')
 AND LPT.shortdescription not like ('%SF PPLO%')               
 AND Exists (Select *                                          
    From #TmpLeaveStatus ETLS                   
    Where ETLS.EventID = L.EventID                         
    AND ETLS.LeaveStatus in ('Approved'))                                              
                                    
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                               
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/***************************************************************************************************                                            
Notes: 25.	If a leave event is closed, last period denied, with no confirmed RTW date coded, send an ADD (A) row with 
			the leave of absence type of USA-Unpaid Leave,the begin and end date would be the end 
			date of the last approved period + 1
****************************************************************************************************/                                                                    
Set @varLogMsg = '25: USA-Unpaid Leave'                                   
                                                                                           
                       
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
 Field1,						-- ADD/CORRECT  (Field1)                      
 Field2,						-- EMPLOYEE ID   (Field2)                                            
 Field3,                        -- EMPLOYEE LAST (Field3)     
 Field4,						-- EMPLOYEE FIRST   (Field4)           
 Field5,						-- WORK_STATE    (Field5)                   
 Field6,                        -- LEAVE_ID     (Field6)  
 Field7,                        -- LEAVE_TYPE   (Field7) 
 Field8,						-- LEAVE OF ABSENCE TYPE  (Field8)     
 Field9,                        -- FIRST DAY OF LEAVE   (Field9)                                                  
 Field10,                       -- LESTIMATED LAST DATE OF LEAVE (Field10)                                                                                                
 Field11,                       -- LAST DAY WORKED   (Field11)                               
 Field12,						-- CONFIRMED RTW DATE    (Field12)   
 Field13,                       -- STATUS     (Field13)                              
 Field14,                    -- REDUCED HOURS   (Field14) 
 Field15,						-- WORK RELATED INDICATOR   (Field15)
 Field20,                       -- Leave Change Count (Field20)  
 Field29						-- Leave Change Field (Field29)  
 )                                                                          
SELECT DISTINCT                                       
  @intJobID														-- mapJobID                 
 ,@intJobRunLogID												-- mapJobRunLogID                        
 ,0																-- mapDirectionFlag         
 ,@intSystemID													-- mapSystemID                                                                                 
 ,@intClientID													-- mapClientID                        
-- ,'D'															-- mapRecordType       
-- ,null															-- mapActionCode        
-- ,NULL															-- mapErrorCode                                  
-- ,CAST(L.EventID as Varchar) + '-' + CAST(L.PeriodID as Varchar)-- KeyField1                                       
-- ,'USA-Unpaid Leave'											-- KeyField2             
-- ,'USA-Unpaid Leave'											-- KeyField3                   
-- ,null															-- ADD/CORRECT					(Field1) Update in Track Changes (use mapActionCode)
-- ,WS.EmployeeID	-- EMPLOYEE ID					(Field2)                                                                     
-- ,EMP.LastName													-- EMPLOYEE LAST				(Field3)
-- ,EMP.FirstName													-- EMPLOYEE FIRST				(Field4)             
-- ,WS.WorkStateProvince											-- WORK_STATE					(Field4)
-- ,L.EventID														-- LEAVE_ID						(Field5)                                                   
 
-- ,CASE
--	WHEN L.PeriodTypeCode = 'RED' THEN 'R'
--	WHEN L.PeriodTypeCode = 'FULL' THEN 'C'
--	WHEN L.PeriodTypeCode = 'INT' THEN '25 Error Out INT'
--	ELSE '25' 
-- END				                							-- LEAVE_TYPE					(Field6)                                                                                              
 
-- ,'USA-Unpaid Leave'											-- LEAVE OF ABSENCE TYPE		(Field7)                           
-- ,( SELECT Convert(VarChar(10),Cast(DateAdd(Day,1,MAX(EndDate)) AS DATETIME),101)                                                                      
--           FROM DataIOFMLLeave DFML                        
--           WHERE DFML.mapJobID = EV.mapJobID                 
--    and DFML.EventID = Ev.EventID                                                                                            
--       And DFML.CurrentStatus = 'Approved')					-- FIRST DAY OF LEAVE			(Field8)  
-- ,( SELECT Convert(VarChar(10),Cast(DateAdd(Day,1,MAX(EndDate)) AS DATETIME),101)                                                                      
--           FROM DataIOFMLLeave DFML                        
--           WHERE DFML.mapJobID = EV.mapJobID                 
--    and DFML.EventID = Ev.EventID                                                                                            
--           And DFML.CurrentStatus = 'Approved')					-- ESTIMATED LAST DATE OF LEAVE	(Field9)                        
-- ,Convert(VarChar(10),Cast(EV.LastWorkDate AS DATETIME),101)	-- LAST DAY WORKED				(Field10)                    
-- ,CASE 
--	WHEN EV.RTWDateTypeCode = 'C'
--	THEN Convert(VarChar(10),Cast(EV.RTWDate AS DATETIME),101)	                                                                 
-- END															-- CONFIRMED RTW DATE			(Field11)                                               
 
-- ,CASE 
-- 	WHEN EV.OpenLeaveIndicatorCode = 'O' THEN 'OPEN'
-- 	ELSE 'CLOSED' 
--END																-- STATUS						(Field12)  
-- ,CASE	
--	WHEN L.PeriodTypeCode = 'RED' 
--		THEN  L.HoursPerWeekScheduledOffQuantity    
-- 	ELSE '0'    
-- END				           									-- REDUCED HOURS				(Field13)
 
-- ,CASE
--	WHEN CTLS.LeaveStatus = 'Approved' 
--	 AND CL.LongDescription like ('%WC%') THEN 'Y'
--	ELSE 'N'
-- END															-- WORK RELATED INDICATOR   	(Field14)
--,0
--,'25: USA-Unpaid Leave'        
--FROM DataIOFMLEvent Ev                       
-- INNER JOIN DataIOFMLEmployee Emp        
--  On Emp.mapJobID   = Ev.mapJobID                                                 
--  And  Emp.PartyID   = Ev.EmployeePartyID 
 
-- INNER JOIN #TmpLeaveStatus CTLS                                                                                                
--  on CTLS.EventID = Ev.EventID      
--  --AND CTLS.LeaveStatus in ('Denied')                                              
--  AND CTLS.PeriodID = (SELECT MAX(CTLS2.PeriodID)                                                                                           
--   FROM #TmpLeaveStatus CTLS2                                                                                     
--   Where CTLS2.EventID = Ev.EventID                                   
--    AND CTLS2.LeaveStatus in ('Denied', 'Approved'))  
 
-- INNER JOIN DataIOFMLLeave L       
--  ON L.mapJobID = Emp.mapJobID                                                       
--  AND L.EventID = Ev.EventID                                             
--  AND L.PeriodID = CTLS.PeriodID   
 
-- Inner Join DataIOFMLRefLeaveClassification CL                                                                     
--  ON CL.mapJobId = Ev.mapJobId                
--  and cl.mapJobRunLogID = ev.mapJobRunLogID   
--  AND CL.ClassificationID = L.ClassificationID    
 
-- LEFT JOIN DataIOFMLRefReasonForLeave Rfl                                                                              
--  ON  Rfl.ID    = Ev.ReasonForLeaveID                                           
--  AND  Rfl.mapJobID  = @intJobID   

-- INNER JOIN #TmpFullLeave CFLS               
--  on CFLS.EventID = Ev.EventID                                                                                           
--  AND CFLS.LeaveStatus in ('Denied')                 
--  AND CFLS.CurrentLeave = 1                                                                                  

-- LEFT Join DataIOTCSDemo TCSDemo
--	ON Emp.mapJobID = TCSDemo.mapJobId
--	and emp.mapJobRunLogID = tcsdemo.mapJobRunLogID
--	AND Emp.TaxPayerID = TCSDemo.EmployeeTaxpayerID 

-- LEFT JOIN #WorkStates WS
--ON WS.EmployeeTaxpayerID = EMP.TaxPayerID	 

--WHERE Emp.mapJobID = @intJobID
-- AND Ev.mapJobRunLogID = @intJobRunLogID                                                                   
-- AND ISNULL(Emp.TaxPayerID,'') != ''                                 
-- AND Ev.OpenLeaveIndicatorCode = 'C'    
-- AND Ev.RTWDateTypeCode != 'C'                                                           
-- --AND EV.RTWDate Is  Null  
-- --AND CTLS.LeaveStatus = 'DENIED' 
-- -- added code BEGIN
-- AND RFL.shortDescription not in ('NEWBORN/MOTHER','PREGNANCY-RELATED')
-- --AND Not Exists (Select * From ArchiveDataIOGenericFMLAHistory ARC Where ARC.mapJobID = 5407 and ARC.Field2 = WS.EmployeeID) 
-- -- added code END                                                                           
-- AND L.PeriodTypeCode not in ('INT')                                          
-- AND Exists (Select *                                               
--    From #TmpLeaveStatus ETLS     
--    Where ETLS.EventID = L.EventID                
--    AND ETLS.LeaveStatus in ('Approved'))                      
  , 'D'															-- mapRecordType       
 ,null															-- mapActionCode        
 ,NULL															-- mapErrorCode                                  
 ,CAST(L.EventID as Varchar) + '-' + CAST(L.PeriodID as Varchar)-- KeyField1    
 ,'USA-Unpaid Leave'											-- KeyField2             
 ,'USA-Unpaid Leave'											-- KeyField3                   
 ,null															-- ADD/CORRECT					(Field1) Update in Track Changes (use mapActionCode)
 ,WS.EmployeeID													-- EMPLOYEE ID					(Field2)                                                                     
 ,EMP.LastName													-- EMPLOYEE LAST				(Field3)
 ,EMP.FirstName													-- EMPLOYEE FIRST				(Field4)             
 ,WS.WorkStateProvince											-- WORK_STATE					(Field4)
 ,L.EventID														-- LEAVE_ID						(Field5)                                                   
 
 ,CASE
	WHEN L.PeriodTypeCode = 'RED' THEN 'R'
	WHEN L.PeriodTypeCode = 'FULL' THEN 'C'
	WHEN L.PeriodTypeCode = 'INT' THEN '25 Error Out INT'
	ELSE '25' 
 END				                							-- LEAVE_TYPE					(Field6)                                                                                              
 
 ,'USA-Unpaid Leave'											-- LEAVE OF ABSENCE TYPE		(Field7)                           
 ,CASE When ISNull(STD.EndDate,'') = '' THEN (SELECT Convert(VarChar(10),Cast(DateAdd(Day,1,MAX(EndDate)) AS DATETIME),101)                                                                      
           FROM DataIOFMLLeave DFML                        
           WHERE DFML.mapJobID = EV.mapJobID                 
			And DFML.EventID = Ev.EventID                                                                                            
			And DFML.CurrentStatus = 'Approved')  Else Convert(VarChar(10),Cast(DateAdd(Day,1,STD.EndDate) AS DATETIME),101) END as LeaveDate 		-- FIRST DAY OF LEAVE			(Field8)  
 ,CASE When ISNull(STD.EndDate,'') = '' THEN (SELECT Convert(VarChar(10),Cast(DateAdd(Day,1,MAX(EndDate)) AS DATETIME),101)                                                                      
           FROM DataIOFMLLeave DFML                        
           WHERE DFML.mapJobID = EV.mapJobID                 
			And DFML.EventID = Ev.EventID                                                                                            
			And DFML.CurrentStatus = 'Approved')  Else Convert(VarChar(10),Cast(DateAdd(Day,1,STD.EndDate) AS DATETIME),101) END as LeaveDate       -- ESTIMATED LAST DATE OF LEAVE	(Field9)                        
 ,Convert(VarChar(10),Cast(EV.LastWorkDate AS DATETIME),101)	-- LAST DAY WORKED				(Field10)                    
 ,CASE 
	WHEN EV.RTWDateTypeCode = 'C'
	THEN Convert(VarChar(10),Cast(EV.RTWDate AS DATETIME),101)	                                                                 
 END															-- CONFIRMED RTW DATE			(Field11)                                               
 
 ,CASE 
 	WHEN EV.OpenLeaveIndicatorCode = 'O' THEN 'OPEN'
 	ELSE 'CLOSED' 
END																-- STATUS						(Field12)  
 ,CASE	
	WHEN L.PeriodTypeCode = 'RED' 
		THEN  L.HoursPerWeekScheduledOffQuantity    
 	ELSE '0'    
 END				           									-- REDUCED HOURS				(Field13)
 
 ,CASE
	WHEN CTLS.LeaveStatus = 'Approved' 
	 AND CL.LongDescription like ('%WC%') THEN 'Y'
	ELSE 'N'
 END															-- WORK RELATED INDICATOR   	(Field14)
,0
,'25: USA-Unpaid Leave'

        
FROM DataIOFMLEvent Ev                             
 INNER JOIN DataIOFMLEmployee Emp        
  On Emp.mapJobID   = Ev.mapJobID                                                 
  And  Emp.PartyID   = Ev.EmployeePartyID 
 
 INNER JOIN #TmpLeaveStatus CTLS                                                                                                
  on CTLS.EventID = Ev.EventID                                                   
  AND CTLS.PeriodID = (SELECT MAX(CTLS2.PeriodID)                                                                                           
   FROM #TmpLeaveStatus CTLS2                                                                                     
   Where CTLS2.EventID = Ev.EventID                                  
    AND CTLS2.LeaveStatus in ('Denied', 'Approved'))  
 
 INNER JOIN DataIOFMLLeave L       
  ON L.mapJobID = Emp.mapJobID                                                       
  AND L.EventID = Ev.EventID                                             
  AND L.PeriodID = CTLS.PeriodID   
 
 Inner Join DataIOFMLRefLeaveClassification CL                                                                     
  ON CL.mapJobId = Ev.mapJobId                
  and cl.mapJobRunLogID = ev.mapJobRunLogID   
  AND CL.ClassificationID = L.ClassificationID    
 
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl                                                                              
  ON  Rfl.ID    = Ev.ReasonForLeaveID                                           
  AND  Rfl.mapJobID  = @intJobID   

 INNER JOIN #TmpFullLeave CFLS               
  on CFLS.EventID = Ev.EventID                                                                                           
  AND CFLS.LeaveStatus in ('Denied','Cancelled')                 
  AND CFLS.CurrentLeave = 1  
  
 left Join #STDApprovedEndDate STD
  on Ev.eventID = STD.EventID                                                                              

 LEFT Join DataIOTCSDemo TCSDemo
	ON Emp.mapJobID = TCSDemo.mapJobId
	and emp.mapJobRunLogID = tcsdemo.mapJobRunLogID
	AND Emp.TaxPayerID = TCSDemo.EmployeeTaxpayerID 

 LEFT JOIN #WorkStates WS
ON WS.EmployeeTaxpayerID = EMP.TaxPayerID	 

WHERE Emp.mapJobID = @intJobID
 AND Ev.mapJobRunLogID = @intJobRunLogID                                                                   
 AND ISNULL(Emp.TaxPayerID,'') != ''                                 
 AND Ev.OpenLeaveIndicatorCode = 'C'    
 AND Ev.RTWDateTypeCode != 'C'                                                           
 -- added code BEGIN
 AND RFL.shortDescription not in ('NEWBORN/MOTHER')--,'PREGNANCY-RELATED')
 -- added code END                                                                           
 AND L.PeriodTypeCode not in ('INT')                                          
 AND Exists (Select *                                               
    From #TmpLeaveStatus ETLS     
    Where ETLS.EventID = L.EventID                
    AND ETLS.LeaveStatus in ('Approved'))      
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                         
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
                                                                                   
/***************************************************************************************************                                            
Notes: 27.	If a leave event is closed, last period approved, with no confirmed RTW date coded, send an ADD (A) row with 
			the leave of absence type of USA-Unpaid Leave,the begin and end date would be the end 
			date of the last approved period + 1
****************************************************************************************************/                                                                    
Set @varLogMsg = '27: USA-Unpaid Leave'                                   
                                                                                           
                       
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
 Field1,      					-- ADD/CORRECT  (Field1)                      
 Field2,                       	-- EMPLOYEE ID   (Field2)                                                                
 Field3,                        -- EMPLOYEE LAST (Field3)     
 Field4,                    	-- EMPLOYEE FIRST   (Field4)           
 Field5,						-- WORK_STATE    (Field5)                   
 Field6,                        -- LEAVE_ID     (Field6)  
 Field7,                        -- LEAVE_TYPE   (Field7) 
 Field8,                    	-- LEAVE OF ABSENCE TYPE  (Field8)     
 Field9,                        -- FIRST DAY OF LEAVE   (Field9)                                                  
 Field10,                       -- LESTIMATED LAST DATE OF LEAVE (Field10)                                                                                                
 Field11,                       -- LAST DAY WORKED   (Field11)                               
 Field12,						-- CONFIRMED RTW DATE    (Field12)   
 Field13,                       -- STATUS     (Field13)                                                                                                
 Field14,                       -- REDUCED HOURS   (Field14) 
 Field15,						-- WORK RELATED INDICATOR   (Field15)
 Field20,  -- Leave Change Count (Field20)  
 Field29						-- Leave Change Field (Field29)       
 )                                                                          
SELECT DISTINCT                                       
  @intJobID														-- mapJobID                 
 ,@intJobRunLogID												-- mapJobRunLogID                        
 ,0																-- mapDirectionFlag         
 ,@intSystemID													-- mapSystemID                                                                                 
 ,@intClientID													-- mapClientID                        
 ,'D'															-- mapRecordType       
 ,null															-- mapActionCode        
 ,NULL															-- mapErrorCode                                                                   
 ,CAST(L.EventID as Varchar) + '-' + CAST(L.PeriodID as Varchar)-- KeyField1                                       
 ,'USA-Unpaid Leave'											-- KeyField2             
 ,'USA-Unpaid Leave'											-- KeyField3                   
 ,'A'															-- ADD/CORRECT					(Field1) Update in Track Changes (use mapActionCode)
 ,WS.EmployeeID													-- EMPLOYEE ID					(Field2)                                                                     
,EMP.LastName													-- EMPLOYEE LAST				(Field3)
 ,EMP.FirstName													-- EMPLOYEE FIRST				(Field4)             
 ,WS.WorkStateProvince											-- WORK_STATE					(Field4)
 ,L.EventID														-- LEAVE_ID						(Field5)                                                   
 
 ,CASE
	WHEN L.PeriodTypeCode = 'RED' THEN 'R'
	WHEN L.PeriodTypeCode = 'FULL' THEN 'C'
	WHEN L.PeriodTypeCode = 'INT' THEN '24 Error Out INT'
	ELSE '24' 
 END				                							-- LEAVE_TYPE					(Field6)                                                                                              
 
 ,'USA-Unpaid Leave'											-- LEAVE OF ABSENCE TYPE		(Field7)            
 , CASE                                                                         
	WHEN Ev.OpenLeaveIndicatorCode = 'C' AND ISNULL(Ev.RTWDate,'') = ''
	THEN ( SELECT Convert(VarChar(10),Cast(DateAdd(Day,1,MAX(EndDate)) AS DATETIME),101)                                                                      
           FROM DataIOFMLLeave DFML                        
           WHERE DFML.mapJobID = EV.mapJobID                 
    and DFML.EventID = Ev.EventID                                                                                            
           And DFML.CurrentStatus = 'Approved')      
    ELSE 'DATE ERROR 8'											--Convert(VarChar(8),GETDATE(),112) 
  END															-- FIRST DAY OF LEAVE			(Field8)  
 , CASE                            
	WHEN Ev.OpenLeaveIndicatorCode = 'C' AND ISNULL(Ev.RTWDate,'') = ''   
    THEN ( SELECT Convert(VarChar(10),Cast(DateAdd(Day,1,MAX(EndDate)) AS DATETIME),101)                 
           FROM DataIOFMLLeave DFML                                                         
           WHERE DFML.mapJobID = EV.mapJobID                                
           and DFML.EventID = Ev.EventID                                                                                            
           And DFML.CurrentStatus = 'Approved')    
    ELSE 'DATE ERROR 9'											--Convert(VarChar(8),GETDATE(),112) 
  END															-- ESTIMATED LAST DATE OF LEAVE	(Field9)                        
 ,Convert(VarChar(10),Cast(EV.LastWorkDate AS DATETIME),101)	-- LAST DAY WORKED				(Field10)                    
 ,CASE 
	WHEN EV.RTWDateTypeCode = 'C'
	THEN Convert(VarChar(10),Cast(EV.RTWDate AS DATETIME),101)	                                                                 
 END															-- CONFIRMED RTW DATE			(Field11)                                               
 
 ,CASE 
 	WHEN EV.OpenLeaveIndicatorCode = 'O' THEN 'OPEN'
 	ELSE 'CLOSED' 
END																-- STATUS						(Field12)  
 ,CASE	
	WHEN L.PeriodTypeCode = 'RED' 
		THEN  L.HoursPerWeekScheduledOffQuantity    
 	ELSE '0'    
 END				           									-- REDUCED HOURS				(Field13)
 
 ,CASE
	WHEN CTLS.LeaveStatus = 'Approved' 
	 AND CL.LongDescription like ('%WC%') THEN 'Y'
	ELSE 'N'
 END															-- WORK RELATED INDICATOR   	(Field14)
,0
,'27: USA-Unpaid Leave'            
FROM DataIOFMLEvent Ev                               
 INNER JOIN DataIOFMLEmployee Emp        
  On Emp.mapJobID   = Ev.mapJobID                                                 
  And  Emp.PartyID   = Ev.EmployeePartyID 
 
 INNER JOIN #TmpLeaveStatus CTLS                                                                                                
  on CTLS.EventID = Ev.EventID      
  AND CTLS.LeaveStatus in ('Approved')                                  
  AND CTLS.PeriodID = (SELECT MAX(CTLS2.PeriodID)                                                    
   FROM #TmpLeaveStatus CTLS2                                                                                     
   Where CTLS2.EventID = Ev.EventID                                                                                 
    AND CTLS2.LeaveStatus in ('Approved'))  
 
 INNER JOIN DataIOFMLLeave L       
ON L.mapJobID = Emp.mapJobID                                                       
  AND L.EventID = Ev.EventID                                             
  AND L.PeriodID = CTLS.PeriodID   
 
 Inner Join DataIOFMLRefLeaveClassification CL                                                                     
  ON CL.mapJobId = Ev.mapJobId                
  and cl.mapJobRunLogID = ev.mapJobRunLogID   
  AND CL.ClassificationID = L.ClassificationID    
 
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl                                                                              
  ON  Rfl.ID    = Ev.ReasonForLeaveID                                           
  AND  Rfl.mapJobID  = @intJobID   

 INNER JOIN #TmpFullLeave CFLS               
  on CFLS.EventID = Ev.EventID                                                                                           
  AND CFLS.LeaveStatus in ('Approved')                 
  AND CFLS.CurrentLeave = 1                                                                                  

 LEFT Join DataIOTCSDemo TCSDemo
	ON Emp.mapJobID = TCSDemo.mapJobId
	and emp.mapJobRunLogID = tcsdemo.mapJobRunLogID
	AND Emp.TaxPayerID = TCSDemo.EmployeeTaxpayerID 

 LEFT JOIN #WorkStates WS
ON WS.EmployeeTaxpayerID = EMP.TaxPayerID	 

WHERE Emp.mapJobID = @intJobID
 AND Ev.mapJobRunLogID = @intJobRunLogID                                                                   
 AND ISNULL(Emp.TaxPayerID,'') != ''                                 
 AND Ev.OpenLeaveIndicatorCode = 'C'    
 AND Ev.RTWDateTypeCode != 'C'                                                                                 
 AND EV.RTWDate Is  Null  
 AND CTLS.LeaveStatus = 'DENIED'                                                                           
 AND L.PeriodTypeCode not in ('INT')                                          
																															   
 AND Exists (Select *                                               
    From #TmpLeaveStatus ETLS     
    Where ETLS.EventID = L.EventID                
    AND ETLS.LeaveStatus in ('Approved'))                            
         
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                         
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

--/***************************************************************************************************                                            
--Notes: 27a.	If a leave event is closed, last period cancelled, with no confirmed RTW date coded, send an ADD (A) row with 
--			the leave of absence type of USA-Unpaid Leave,the begin and end date would be the end 
--			date of the last approved period + 1
--****************************************************************************************************/                                                                    
--Set @varLogMsg = '27a: USA-Unpaid Leave'                                   
                                                                                           
                       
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
-- Field1,      					-- ADD/CORRECT  (Field1)                      
-- Field2,                       	-- EMPLOYEE ID   (Field2)                                                                
-- Field3,                        -- EMPLOYEE LAST (Field3)     
-- Field4,                    	-- EMPLOYEE FIRST   (Field4)        
-- Field5,						-- WORK_STATE    (Field5)                   
-- Field6,                        -- LEAVE_ID     (Field6)  
-- Field7,                        -- LEAVE_TYPE   (Field7) 
-- Field8,                    	-- LEAVE OF ABSENCE TYPE  (Field8)     
-- Field9,                        -- FIRST DAY OF LEAVE   (Field9)                                              
-- Field10,                       -- LESTIMATED LAST DATE OF LEAVE (Field10)                                                                                                
-- Field11,                       -- LAST DAY WORKED   (Field11)                               
-- Field12,						-- CONFIRMED RTW DATE    (Field12)   
-- Field13,                       -- STATUS     (Field13)                                                                                                
-- Field14,                       -- REDUCED HOURS   (Field14) 
-- Field15,						-- WORK RELATED INDICATOR   (Field15)
-- Field20,						-- Leave Change Count (Field20)  
-- Field29						-- Leave Change Field (Field29)       
-- )                                                                          
--SELECT DISTINCT                                       
--  @intJobID														-- mapJobID                 
-- ,@intJobRunLogID												-- mapJobRunLogID                        
-- ,0																-- mapDirectionFlag         
-- ,@intSystemID													-- mapSystemID                                                                                 
-- ,@intClientID													-- mapClientID                        
-- , 'D'															-- mapRecordType       
-- ,null															-- mapActionCode        
-- ,NULL															-- mapErrorCode          
-- ,CAST(L.EventID as Varchar) + '-' + CAST(L.PeriodID as Varchar)-- KeyField1                                       
-- ,'USA-Unpaid Leave'											-- KeyField2             
-- ,'USA-Unpaid Leave'											-- KeyField3                   
-- ,'A'															-- ADD/CORRECT					(Field1) Update in Track Changes (use mapActionCode)
-- ,WS.EmployeeID													-- EMPLOYEE ID					(Field2)                                                                     
--,EMP.LastName													-- EMPLOYEE LAST				(Field3)
-- ,EMP.FirstName													-- EMPLOYEE FIRST				(Field4)             
-- ,WS.WorkStateProvince											-- WORK_STATE					(Field4)
-- ,L.EventID														-- LEAVE_ID						(Field5)                                                   
 
-- ,CASE
--	WHEN L.PeriodTypeCode = 'RED' THEN 'R'
--	WHEN L.PeriodTypeCode = 'FULL' THEN 'C'
--	WHEN L.PeriodTypeCode = 'INT' THEN '24 Error Out INT'
--	ELSE '24' 
-- END				                							-- LEAVE_TYPE					(Field6)                                                                                              
 
-- ,'USA-Unpaid Leave'											-- LEAVE OF ABSENCE TYPE		(Field7)                           
-- , ( SELECT Convert(VarChar(10),Cast(DateAdd(Day,1,MAX(EndDate)) AS DATETIME),101)                                                                      
--           FROM DataIOFMLLeave DFML                        
--           WHERE DFML.mapJobID = EV.mapJobID                 
--    and DFML.EventID = Ev.EventID                                                                                            
--           And DFML.CurrentStatus = 'Approved')			    	-- FIRST DAY OF LEAVE			(Field8)  
-- , ( SELECT Convert(VarChar(10),Cast(DateAdd(Day,1,MAX(EndDate)) AS DATETIME),101)                 
--           FROM DataIOFMLLeave DFML                                                         
--           WHERE DFML.mapJobID = EV.mapJobID                                
--           and DFML.EventID = Ev.EventID                                                                                            
--           And DFML.CurrentStatus = 'Approved')  				-- LAST DATE OF LEAVE	(Field9)                        
-- ,Convert(VarChar(10),Cast(EV.LastWorkDate AS DATETIME),101)	-- LAST DAY WORKED				(Field10)                    
-- ,CASE 
--	WHEN EV.RTWDateTypeCode = 'C'
--	THEN Convert(VarChar(10),Cast(EV.RTWDate AS DATETIME),101)	                                                                 
-- END															-- CONFIRMED RTW DATE			(Field11)                                       
 
-- ,'CLOSED'														-- STATUS						(Field12)  
-- ,CASE	
--	WHEN L.PeriodTypeCode = 'RED' 
--		THEN  L.HoursPerWeekScheduledOffQuantity    
-- 	ELSE '0'    
-- END				           									-- REDUCED HOURS				(Field13)
 
-- ,CASE
--	WHEN CTLS.LeaveStatus = 'Approved' 
--	 AND CL.LongDescription like ('%WC%') THEN 'Y'
--	ELSE 'N'
-- END															-- WORK RELATED INDICATOR   	(Field14)
--,0
--,'27: USA-Unpaid Leave'            

--FROM DataIOFMLEvent Ev                               
-- INNER JOIN DataIOFMLEmployee Emp        
--  On Emp.mapJobID   = Ev.mapJobID                     
--  And  Emp.PartyID   = Ev.EmployeePartyID 
 
-- INNER JOIN #TmpLeaveStatus CTLS                                                                                                
--  on CTLS.EventID = Ev.EventID      
--  AND CTLS.LeaveStatus in ('Approved')                                              
--  AND CTLS.PeriodID = (SELECT MAX(CTLS2.PeriodID)                                                    
--   FROM #TmpLeaveStatus CTLS2                                                                                     
--   Where CTLS2.EventID = Ev.EventID                                                                                 
--    AND CTLS2.LeaveStatus in ('Approved'))  
 
-- INNER JOIN DataIOFMLLeave L       
--ON L.mapJobID = Emp.mapJobID                                                       
--  AND L.EventID = Ev.EventID                                             
--  AND L.PeriodID = CTLS.PeriodID   
 
-- Inner Join DataIOFMLRefLeaveClassification CL                 
--  ON CL.mapJobId = Ev.mapJobId                
--  and cl.mapJobRunLogID = ev.mapJobRunLogID   
--  AND CL.ClassificationID = L.ClassificationID    
 
-- inner JOIN DataIOFMLRefReasonForLeave Rfl                                                                              
--  ON  Rfl.ID    = Ev.ReasonForLeaveID                                           
--  AND  Rfl.mapJobID  = @intJobID   

-- INNER JOIN #TmpFullLeave CFLS               
--  on CFLS.EventID = Ev.EventID                                                                                           
--  AND CFLS.LeaveStatus in ('Approved')                 
--  AND CFLS.CurrentLeave = 1                                                                                  


-- left JOIN #WorkStates WS
--ON WS.EmployeeTaxpayerID = EMP.TaxPayerID	 

--WHERE Emp.mapJobID = @intJobID
-- AND Ev.mapJobRunLogID = @intJobRunLogID                                                                   
-- AND ISNULL(Emp.TaxPayerID,'') != ''                                 
-- AND Ev.OpenLeaveIndicatorCode = 'C'    
-- AND Ev.RTWDateTypeCode != 'C'                                                                                                                                                         
-- AND L.PeriodTypeCode not in ('INT')      
         
--Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                         
--Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
/********************************************************************************                                                    
Notes 27:	If we have sent a pending row (Leave of Absence Type USA-Pending Leave) 
		and then the leave is closed because it is denied, no approved leave periods, 
		send a Leave of Absence type of Administrative leave with the leave begin date 
		and end date would be equal to the begin date of the pending row that 
		was previously sent                  
*******************************************************************/                                           
Set @varLogMsg = 'Leave Absence Type of Administrative Leave'      
                                       
                               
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
 Field1,                        -- ADD/CORRECT  (Field1)                      
 Field2,                   -- EMPLOYEE ID   (Field2)                                
 Field3,                        -- EMPLOYEE LAST (Field3)     
 Field4,                        -- EMPLOYEE FIRST   (Field4)                                                 
 Field5,						-- WORK_STATE    (Field5)                                                                                   
 Field6,						-- LEAVE_ID     (Field6)                                                                                                
 Field7,                        -- LEAVE_TYPE   (Field7)                                                                         
 Field8,                        -- LEAVE OF ABSENCE TYPE  (Field8)                                       
 Field9,                        -- FIRST DAY OF LEAVE   (Field9)                                                  
 Field10,                       -- LESTIMATED LAST DATE OF LEAVE (Field10)                                                             
 Field11,                       -- LAST DAY WORKED   (Field11)                       
 Field12,						-- CONFIRMED RTW DATE    (Field12)                                 
 Field13,						-- STATUS     (Field13)  
 Field14,                       -- REDUCED HOURS   (Field14) 
 Field15,                       -- WORK RELATED INDICATOR   (Field15)
 Field20						-- Leave Change Count (Field20)              
 )                                                             
SELECT DISTINCT                      
  @intJobID														-- mapJobID              
 ,@intJobRunLogID												-- mapJobRunLogID                                                                                       
 ,0																-- mapDirectionFlag                                                                 
 ,@intSystemID													-- mapSystemID                        
 ,@intClientID													-- mapClientID                        
 ,'D'															-- mapRecordType                                                                                          
 ,NULL															-- mapActionCode   
 ,NULL															-- mapErrorCode                                                                                  
 ,CAST(L.EventID as Varchar) + '-' +  CAST(L.PeriodID as Varchar)-- KeyField1                              
 ,'USA-Administrative Leave'									-- KeyField2                              
 ,'USA-Administrative Leave'									-- KeyField3                 
 ,null															-- ADD/CORRECT					(Field1)                                                                     
 ,WS.EmployeeID													-- EMPLOYEE ID					(Field2)                          
 ,EMP.LastName													-- EMPLOYEE LAST				(Field3)
 ,EMP.FirstName													-- EMPLOYEE FIRST				(Field4)
 ,WS.WorkStateProvince											-- WORK_STATE					(Field5)
 ,L.EventID														-- LEAVE_ID						(Field6)                                       
 
 ,CASE
	WHEN L.PeriodTypeCode = 'RED' THEN 'R'
	WHEN L.PeriodTypeCode = 'FULL' THEN 'C'
	ELSE 'Error Out INT' 
 END				                							-- LEAVE_TYPE					(Field6)                                                 
 ,'USA-Administrative Leave'		     						-- LEAVE OF ABSENCE TYPE		(Field7)                       
 ,Convert(VarChar(10),Cast(PEN.Field9 AS DATETIME),101)			-- FIRST DAY OF LEAVE			(Field8)                                                           
 ,Convert(VarChar(10),Cast(PEN.Field9 AS DATETIME),101)   	    -- ESTIMATED LAST DATE OF LEAVE	(Field9)              
 ,Convert(VarChar(10),Cast(EV.LastWorkDate AS DATETIME),101)	-- LAST DAY WORKED				(Field10)                                                                                                 
 ,CASE 
	WHEN EV.RTWDateTypeCode = 'C'
	THEN Convert(VarChar(10),Cast(EV.RTWDate AS DATETIME),101)	                                  
 END															-- CONFIRMED RTW DATE			(Field11)                                             
 
 ,CASE 
	WHEN EV.OpenLeaveIndicatorCode = 'O' THEN 'OPEN'
	ELSE 'CLOSED' 
 END															-- STATUS						(Field12)         
 
 ,CASE	
	WHEN L.PeriodTypeCode = 'RED' 
		THEN  L.HoursPerWeekScheduledOffQuantity    
 	ELSE '0'    
 END				          									-- REDUCED HOURS				(Field13)                                          
 
 ,CASE
	WHEN CTLS.LeaveStatus = 'Approved' 
	 AND CL.LongDescription like ('%WC%') THEN 'Y'
	ELSE 'N'
 END															-- WORK RELATED INDICATOR   	(Field14) 
 ,0       
FROM DataIOFMLEvent Ev              
 
 INNER JOIN DataIOFMLEmployee Emp    
	ON Emp.mapJobID   = Ev.mapJobID      
	AND emp.mapJobRunLogID = ev.mapJobRunLogID                                                                               
	And  Emp.PartyID   = Ev.EmployeePartyID                                                                                                   
 
 LEFT JOIN DataIOFMLRefReasonForLeave RFL                          
	ON  RFL.ID    = Ev.ReasonForLeaveID                  
	AND  RFL.mapJobID  = ev.mapJobID      
	AND rfl.mapJobRunLogID = ev.mapJobRunLogID                                                                                      
 
 INNER JOIN #TmpFullLeave CTLS   
	ON CTLS.EventID = Ev.EventID     
	AND CTLS.CurrentLeave = 1  
	AND CTLS.LeaveStatus in ('DENIED')
 
 INNER JOIN DataIOFMLLeave L                                            
	ON L.mapJobID = Emp.mapJobID    
	AND l.mapJobRunLogID = Emp.mapJobRunLogID   
	AND L.EventID = Ev.EventID  
	AND L.PeriodID = CTLS.PeriodID
  
  Inner JOIN #TmpPENDates PEN
  on Pen.field6 = cast(EV.EventID as varchar)
  AND PEN.Latest = 1

 Inner Join DataIOFMLRefLeaveClassification CL                                                                              
	ON CL.mapJobId = L.mapJobID       
	AND cl.mapJobRunLogID = L.mapJobRunLogID                   
	AND CL.ClassificationID = L.ClassificationID

 LEFT JOIN DataIOTCSDemo TCSDemo
	On Emp.mapJobID = TCSDemo.mapJobId
	 AND emp.mapJobRunLogID = TCSDemo.mapJobRunLogID
	 AND Emp.TaxPayerID = TCSDemo.EmployeeTaxpayerID 	                              
  
  LEFT JOIN #WorkStates WS
  ON WS.EmployeeTaxpayerID = EMP.TaxPayerID	 	 
                 
WHERE ev.mapJobID = @intJobID 
	AND Ev.mapJobRunLogID = @intJobRunLogID               
	AND ISNULL(Emp.TaxPayerID,'') != ''        
	AND CTLS.LeaveStatus in ('Denied')
	AND  L.PeriodTypeCode not in ('INT')  
	AND EV.OpenLeaveIndicatorCode = 'C'                                                                               
	AND RTWDate is NULL
	--AND RTWDateTypeCode = 'C' 
		AND Not Exists (Select *          
		From #TmpLeaveStatus ETLS                                                                                                    
		Where ETLS.EventID = L.EventID)        
	AND Not Exists (Select EventID from #TmpSTDBeginDate where EventID = Ev.EventID and CurrentStatus = 'APPROVED')                               
	AND Not Exists (Select EventID from #TmpSTDFMLLastBeginDate where EventID = Ev.EventID)                                                                 
                                               
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))       
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  


/********************************************************************************     
Notes 28:	If we have sent a pending row (Leave of Absence Type USA-Pending Leave) and then 
the leave is cancelled, no approved leave periods send an ADD (A) row with the Confirmed RTW 
date equal to the begin date of the leave row that had been sent with a closed status
*******************************************************************/                                                              
Set @varLogMsg = 'Leave Absence Type of Administrative Leave'      
                                                                 
                                                 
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
 Field1, 														-- ADD/CORRECT  (Field1)
 Field2,                        								-- EMPLOYEE ID   (Field2)
 Field3,           												-- EMPLOYEE LAST (Field3)
 Field4,                        								-- EMPLOYEE FIRST   (Field4)
 Field5,														-- WORK_STATE    (Field5)
 Field6,                        								-- LEAVE_ID     (Field6)
 Field7,                        								-- LEAVE_TYPE   (Field7)
 Field8,                  										-- LEAVE OF ABSENCE TYPE  (Field8)
 Field9,   														-- FIRST DAY OF LEAVE   (Field9)
 Field10,         												-- LESTIMATED LAST DATE OF LEAVE (Field10)
 Field11,                       								-- LAST DAY WORKED   (Field11)
 Field12,														-- CONFIRMED RTW DATE    (Field12)
 Field13,             											-- STATUS     (Field13)
 Field14,                       								-- REDUCED HOURS   (Field14) 
 Field15,          												-- WORK RELATED INDICATOR   (Field15)
 Field20          												-- Leave Change Count (Field20)
 )                                                                                               
SELECT DISTINCT                                                                                                
  @intJobID														-- mapJobID                    
 ,@intJobRunLogID												-- mapJobRunLogID                                                                                                  
 ,0																-- mapDirectionFlag                                                                                                
 ,@intSystemID													-- mapSystemID                
 ,@intClientID													-- mapClientID  
 ,'D'															-- mapRecordType                                                                                                  
 ,NULL															-- mapActionCode                                                      
 ,NULL															-- mapErrorCode                                                                                                  
 ,CAST(L.EventID as Varchar) + '-' +  CAST(L.PeriodID as Varchar)-- KeyField1                
 ,'USA-Administrative Leave'									-- KeyField2                              
 ,'USA-Administrative Leave'									-- KeyField3                 
 ,null															-- ADD/CORRECT					(Field1)                                                         
 ,WS.EmployeeID													-- EMPLOYEE ID					(Field2)
 ,EMP.LastName													-- EMPLOYEE LAST				(Field3)
 ,EMP.FirstName													-- EMPLOYEE FIRST				(Field4)
 ,WS.WorkStateProvince											-- WORK_STATE					(Field5)
 ,L.EventID														-- LEAVE_ID						(Field6)      
 
 ,CASE
	WHEN L.PeriodTypeCode = 'RED' THEN 'R'
	WHEN L.PeriodTypeCode = 'FULL' THEN 'C'
	ELSE 'Error Out INT' 
 END				             								-- LEAVE_TYPE					(Field6)            
 ,'USA-Administrative Leave'		      						-- LEAVE OF ABSENCE TYPE		(Field7)                                             
 ,Convert(VarChar(10),Cast(L.BeginDate AS DATETIME),101)		-- FIRST DAY OF LEAVE			(Field8)                                                                                              
 ,Convert(VarChar(10),Cast(L.BeginDate AS DATETIME),101)        -- ESTIMATED LAST DATE OF LEAVE	(Field9)     
 ,Convert(VarChar(10),Cast(EV.LastWorkDate AS DATETIME),101)	-- LAST DAY WORKED				(Field10)   
 ,CASE 
	WHEN EV.RTWDateTypeCode = 'C'
	THEN Convert(VarChar(10),Cast(EV.RTWDate AS DATETIME),101)	                                                                 
 END															-- CONFIRMED RTW DATE			(Field11)                      
 
 ,CASE 
	WHEN EV.OpenLeaveIndicatorCode = 'O' THEN 'OPEN'
	ELSE 'CLOSED' 
 END															-- STATUS						(Field12)                               
 
 ,CASE	
	WHEN L.PeriodTypeCode = 'RED' 
		THEN  L.HoursPerWeekScheduledOffQuantity    
 	ELSE '0'    
 END				           									-- REDUCED HOURS				(Field13)                             
 
 ,CASE
	WHEN CTLS.LeaveStatus = 'Approved' 
	 AND CL.LongDescription like ('%WC%') THEN 'Y'
	ELSE 'N'
 END															-- WORK RELATED INDICATOR   	(Field14) 
 ,0                                                                                             
FROM DataIOFMLEvent Ev        
 
 INNER JOIN DataIOFMLEmployee Emp                
	ON Emp.mapJobID   = Ev.mapJobID      
	AND emp.mapJobRunLogID = ev.mapJobRunLogID                                                                           
	And  Emp.PartyID   = Ev.EmployeePartyID          
 
 LEFT JOIN DataIOFMLRefReasonForLeave RFL    
	ON  RFL.ID    = Ev.ReasonForLeaveID                  
	AND  RFL.mapJobID  = ev.mapJobID      
	AND rfl.mapJobRunLogID = ev.mapJobRunLogID                                     
 
 INNER JOIN #TmpFullLeave CTLS                                                                   
	ON CTLS.EventID = Ev.EventID     
	AND CTLS.CurrentLeave = 1  
	AND CTLS.LeaveStatus in ('CANCELLED')
 
 INNER JOIN DataIOFMLLeave L                            
	ON L.mapJobID = Emp.mapJobID    
	AND l.mapJobRunLogID = Emp.mapJobRunLogID                                                                                                
	AND L.EventID = Ev.EventID  
	AND L.PeriodID = CTLS.PeriodID
  
  Inner JOIN #TmpPENDates PEN
  on SUBSTRING(cast(Pen.field6 as varchar),0,CHARINDEX('-',Pen.field6,0)) = cast(EV.EventID as varchar)
  AND PEN.Latest = 1

 Inner Join DataIOFMLRefLeaveClassification CL                                                                              
	ON CL.mapJobId = L.mapJobID       
	AND cl.mapJobRunLogID = L.mapJobRunLogID                                          
	AND CL.ClassificationID = L.ClassificationID

 LEFT JOIN DataIOTCSDemo TCSDemo
	On Emp.mapJobID = TCSDemo.mapJobId
	 AND emp.mapJobRunLogID = TCSDemo.mapJobRunLogID
	 AND Emp.TaxPayerID = TCSDemo.EmployeeTaxpayerID 	                                                         
  
  LEFT JOIN #WorkStates WS
  ON WS.EmployeeTaxpayerID = EMP.TaxPayerID	 	 
                 
WHERE ev.mapJobID = @intJobID 
	AND Ev.mapJobRunLogID = @intJobRunLogID                                      
	AND ISNULL(Emp.TaxPayerID,'') != ''    
	AND CTLS.LeaveStatus in ('CANCELLED')
	AND  L.PeriodTypeCode not in ('INT')  
	AND EV.OpenLeaveIndicatorCode = 'C'                 
	AND RTWDate is not NULL
	--AND RTWDateTypeCode = 'C'                                                    
	AND Not Exists (Select *          
		From #TmpLeaveStatus ETLS                              
		Where ETLS.EventID = L.EventID)                                                                                     
	AND Not Exists (Select EventID from #TmpSTDBeginDate where EventID = Ev.EventID and CurrentStatus = 'APPROVED')           
	AND Not Exists (Select EventID from #TmpSTDFMLLastBeginDate where EventID = Ev.EventID)                         
                                                                                                      
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                                                                                         
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  


/********************************************************************************     
Notes 31.	If we have sent a row on the file and then the leave event (all periods) is cancelled, 
send an A row on the file with a confirmed RTW date equal to the earliest begin date of the leave that had been sent
*******************************************************************/                      
Set @varLogMsg = 'USA-Unpaid Leave - Cancelled 31'      
                                                                 
                                                         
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
 Field1, -- ADD/CORRECT  (Field1)                      
 Field2,                        -- EMPLOYEE ID   (Field2)                                                                          
 Field3,           -- EMPLOYEE LAST (Field3)     
 Field4,                        -- EMPLOYEE FIRST   (Field4)                                                                  
 Field5,						-- WORK_STATE    (Field5)                                 
 Field6,                        -- LEAVE_ID     (Field6)                                  
 Field7,                        -- LEAVE_TYPE   (Field7)                                                                         
 Field8,                  -- LEAVE OF ABSENCE TYPE  (Field8)                                         
 Field9,   -- FIRST DAY OF LEAVE   (Field9)                                                  
 Field10,         -- LESTIMATED LAST DATE OF LEAVE (Field10)                                                                                                
 Field11,                       -- LAST DAY WORKED   (Field11)      
 Field12,						-- CONFIRMED RTW DATE    (Field12)                                
 Field13,             -- STATUS     (Field13)                  
 Field14,                       -- REDUCED HOURS   (Field14) 
 Field15,          -- WORK RELATED INDICATOR   (Field15)
 Field20          -- Leave Change Count (Field20)              
 )  
SELECT DISTINCT                                                                                                
  @intJobID														-- mapJobID                    
 ,@intJobRunLogID												-- mapJobRunLogID                                                                                                  
 ,0																-- mapDirectionFlag                                                                                                
 ,@intSystemID													-- mapSystemID                
 ,@intClientID													-- mapClientID  
 , 'D'															-- mapRecordType                                            
 ,NULL															-- mapActionCode                                                      
 ,NULL															-- mapErrorCode           
 ,CAST(L.EventID as Varchar) + '-' +  CAST(L.PeriodID as Varchar)-- KeyField1                                      
 ,'USA-Unpaid Leave'											-- KeyField2                              
 ,'USA-Unpaid Leave'											-- KeyField3                 
 ,null															-- ADD/CORRECT					(Field1)                                                         
 ,WS.EmployeeID													-- EMPLOYEE ID					(Field2)                                         
 ,EMP.LastName													-- EMPLOYEE LAST				(Field3)
 ,EMP.FirstName													-- EMPLOYEE FIRST				(Field4)
 ,WS.WorkStateProvince											-- WORK_STATE					(Field5)
 ,L.EventID														-- LEAVE_ID						(Field6)      
 
 ,CASE
	WHEN L.PeriodTypeCode = 'RED' THEN 'R'
	WHEN L.PeriodTypeCode = 'FULL' THEN 'C'
	ELSE 'Error Out INT' 
 END				             								-- LEAVE_TYPE					(Field6)                                                                                              
 ,'USA-Unpaid Leave'		      								-- LEAVE OF ABSENCE TYPE		(Field7)                                             
 ,''															-- FIRST DAY OF LEAVE			(Field8)                                                                                              
 ,''													        -- ESTIMATED LAST DATE OF LEAVE	(Field9)     
 ,''															-- LAST DAY WORKED				(Field10)   
 ,Convert(VarChar(10),Cast(EV.BeginDate AS DATETIME),101)		-- CONFIRMED RTW DATE			(Field11)                      
 
 ,CASE 
	WHEN EV.OpenLeaveIndicatorCode = 'O' THEN 'OPEN'
	ELSE 'CLOSED' 
 END															-- STATUS						(Field12)                               
 
 ,CASE	
	WHEN L.PeriodTypeCode = 'RED' 
		THEN  L.HoursPerWeekScheduledOffQuantity    
 	ELSE '0'    
 END				           									-- REDUCED HOURS				(Field13)                             
 
 ,CASE
	WHEN CTLS.LeaveStatus = 'Approved' 
	 AND CL.LongDescription like ('%WC%') THEN 'Y'
	ELSE 'N'
 END															-- WORK RELATED INDICATOR   	(Field14) 
 ,0                                                                                             
FROM DataIOFMLEvent Ev        
 
 INNER JOIN DataIOFMLEmployee Emp                
	ON Emp.mapJobID   = Ev.mapJobID      
	AND emp.mapJobRunLogID = ev.mapJobRunLogID                                                                           
	And  Emp.PartyID   = Ev.EmployeePartyID          
 
 LEFT JOIN DataIOFMLRefReasonForLeave RFL    
	ON  RFL.ID    = Ev.ReasonForLeaveID                  
	AND  RFL.mapJobID  = ev.mapJobID      
	AND rfl.mapJobRunLogID = ev.mapJobRunLogID                                     
 
 INNER JOIN #TmpFullLeave CTLS                                                                   
	ON CTLS.EventID = Ev.EventID     
	AND CTLS.CurrentLeave = 1  
	AND CTLS.LeaveStatus in ('CANCELLED')
 
 INNER JOIN DataIOFMLLeave L                            
	ON L.mapJobID = Emp.mapJobID    
	AND l.mapJobRunLogID = Emp.mapJobRunLogID                                                                                                
	AND L.EventID = Ev.EventID  
	AND L.PeriodID = CTLS.PeriodID

 Inner Join DataIOFMLRefLeaveClassification CL                                                                              
	ON CL.mapJobId = L.mapJobID       
	AND cl.mapJobRunLogID = L.mapJobRunLogID                                          
	AND CL.ClassificationID = L.ClassificationID                                                       
  
  LEFT JOIN #WorkStates WS
  ON WS.EmployeeTaxpayerID = EMP.TaxPayerID	 	 
                 
WHERE ev.mapJobID = @intJobID 
	AND Ev.mapJobRunLogID = @intJobRunLogID                                      
	AND ISNULL(Emp.TaxPayerID,'') != ''    
	AND CTLS.LeaveStatus in ('CANCELLED')
	AND  L.PeriodTypeCode not in ('INT')  
	AND EV.OpenLeaveIndicatorCode = 'C'                 
	AND EV.ClosedReasonCode = 'CANC'
	AND RTWDate is not NULL                                                  
	AND Not Exists (Select *          
		From #TmpLeaveStatus ETLS                              
		Where ETLS.EventID = L.EventID)                                                                                     
	AND Not Exists (Select EventID from #TmpSTDBeginDate where EventID = Ev.EventID and CurrentStatus = 'APPROVED')           
	AND Not Exists (Select EventID from #TmpSTDFMLLastBeginDate where EventID = Ev.EventID)                        
                                                                                                      
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                                                                                   
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/******************************************************************  
	Trailer Record Mapping  
*******************************************************************/  
Set @varLogMsg = 'Trailer Record Mapping'   

Select @key = 'F'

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
	Field3)
Select Distinct
	@intJobID,														-- mapJobID  
	@intJobRunLogID,												-- mapJobRunLogID  
	0,																-- mapDirectionFlag  
	@intSystemID,													-- mapSystemID  
	@intClientID,													-- mapClientID  
	'TR',															-- mapRecordType  
	NULL,															-- mapActionCode  
	NULL,															-- mapErrorCode  
	@key,															-- KeyField1  
	@key,															-- KeyField2  
	@key,															-- KeyField3
	'F',															-- RecordType
	'06957_AMT_WORKDAY_EXTRACT',									-- File ID
	(SELECT COUNT(*) FROM DataIOGenericFMLA 
		WHERE MAPJOBID = @intJobID AND mapActionCode in ('A','C','N')
		AND MapErrorCode is null AND mapRecordType = 'D' )			-- Record Count


Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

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
