Create Procedure stage.sp_CustomTrackChange_Thomson_Reuters_FML_Payroll_V2_SC ( 
 @intClientID  as int,                                                                                      
 @intJobID   as int,
 @intJobRunLogID  as int,
 @intTestMode  as int,
 @intAuditMode  as int,
 @intTrackChanges as int)                                                                                      
                                                                                      
As Begin                                                                              
/******************************************************************                                                                                      
Purpose :                                                                                      
Returns : None                                                                                      
Authors : Séamus Cunningham 12-September-2018                                                                                      
History :                                                                                      
Notes :                                                                                      
*******************************************************************/    
 Declare @varStoredProc varchar(200)                                                                                      
 Declare @varLogMsg  varchar(500)                                                                                      
 Declare @vcRegValue  varchar(255)                                                                                      
 Declare @varSPName  varchar(200)                                                                                      
 Declare @varMessage  varchar(200)                                                                                      
 Declare @varCount  Int                                                                                      
 Declare @RunDate  DateTime                                                                                      
 Declare @sRunDate  VarChar(8)                                                                                      
 Declare @RowCount  Int        

  /*                                                                                      
  DECLARE @intClientID  int                                                                                      
  DECLARE @intJobID   int                                                                                      
  DECLARE @intJobRunLogID int                        
  DECLARE @intTestMode  int                                                                 
  DECLARE @intAuditMode  int                           
  DECLARE @intTrackChanges int                                                             
                                                            
  SET  @intClientID		= 22028    
  SET  @intJobID		= 5923                  
  SET  @intJobRunLogID	= -1                               
  SET  @intTestMode		= 0                                     
  SET  @intAuditMode	= 0                                        
  SET  @intTrackChanges = 1                                         
 */  
  SET @varStoredProc = object_name(@@procid)

 Begin Try                                                                                      
                                                                             
  If (@intTrackChanges=1)                                                     
  Begin                                                                                        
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
     Set @runDate = GetDate()                                                                                      
    End                                                                                      
   Else                                                                                      
    Begin                                                                                      
     Set @runDate = Convert (DateTime, @vcRegValue)                                                                                      
    End                                                                                      
                                                                                      
   Set @sRunDate = Convert (VarChar(8),@RunDate,112)                                                                                       
   Set @vcRegValue = NULL                                                                                      
                                                                   
   Set @varLogMsg = @varLogMsg + ' - ' + @sRunDate               
   Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/*************************************************************************                                      
#1. Error Out Pending Leaves   
Notes: Don't Report Pending Leaves                                                                              
*************************************************************************/ 
Set  @varLogMsg = 'Error Out Pending Leaves' 

Update D                         
Set mapErrorCode = '94',                                                                                      
    Field40 = 94,                                                                     
    Field50 = @varLogMsg   
From DataIOGenericFMLA D    
Where D.mapJobID = @intJobID 
	AND D.mapRecordType = 'D'                                             
	AND D.mapDirectionFlag = 0                                                                                      
	AND D.mapErrorCode Is Null                                                               
	AND D.KeyField2 Like ('%USA-Pending Leave%')

Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)                                   
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   

/*************************************************************************                                      
#6. Error out previous type when more than one Close record  
Notes:                                                                                  
*************************************************************************/ 
Set  @varLogMsg = 'Error out Multi Closed Rows'  

Select KeyField1, KeyField2, KeyField3, mapActionCode, CONVERT(VARCHAR(10), Cast(Field9 AS DATE), 112) as BeginDate,
	ROW_NUMBER() OVER(PARTITION BY KeyField1 ORDER BY  CONVERT(VARCHAR(10), Cast(Field9 AS DATE), 112) Desc) AS RowNumber
into #TempClosed 
From DataIOGenericFMLA 
Where MapJobID = @intJobID
AND mapErrorCode Is Null 
AND isnull(mapActionCode,'') in ('C','N')
and KeyField3 Like '%Closed%'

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
And D.mapActionCode Is not Null
and D.KeyField3 Like '%Closed%'  

/*************************************************************************                                      
#6. Error out Change Prior to last reported open
Notes:                                                                                  
*************************************************************************/ 
Set  @varLogMsg = 'Change Prior to last reported open'  

Select KeyField1, KeyField2, KeyField3, mapActionCode, CONVERT(VARCHAR(10), Cast(Field9 AS DATE), 112) as BeginDate,
	ROW_NUMBER() OVER(PARTITION BY KeyField1 ORDER BY  CONVERT(VARCHAR(10), Cast(Field9 AS DATE), 112) Desc) AS RowNumber
into #TempPREOpen
From ArchiveDataIOGenericFMLA  
Where MapJobID = @intJobID
AND mapErrorCode Is Null 
and KeyField3 Like '%Open%'
and KeyField2 <> 'USA-Unpaid Leave'

Update D                         
	Set mapErrorCode = '92',                                                                                      
    Field40 = 92,                                                                     
    Field50 = @varLogMsg    
From DataIOGenericFMLA D  
	
	Join #TempPREOpen T
	On  T.KeyField1 = D.KeyField1  
    And T.KeyField2 = D.KeyField2                                                                               
	And T.KeyField3 = D.KeyField3 
	And Cast(T.BeginDate as date) <= Cast(D.Field10 as Date)
	And T.RowNumber > 1

Where D.mapJobID = @intJobID                                                                                 
And D.mapRecordType = 'D'                                             
And D.mapDirectionFlag = 0                                                                                      
And D.mapErrorCode Is Null
And D.mapActionCode Is not Null
and D.KeyField3 Like '%OPEN%'  

/******************************************************************
Notes  Update the Changed Records to report required fileds only
*******************************************************************/ 
Set  @varLogMsg = 'Update the Changed Records to report required fileds only' 

Update D1   
	Set 
		D1.Field1 = Case When D1.mapActionCode = 'C' then 'C' Else 'A' End,
		D1.Field31 = Case When D1.KeyField3 Like '%Open%'	and isnull(D1.Field9,'')  <> isnull(D2.Field9,'')  Then 1 Else 0 End, 
		D1.Field32 = Case When D1.KeyField3 Like '%Open%'	and isnull(D1.Field10,'') <> isnull(D2.Field10,'') Then 1 Else 0 End,
		D1.Field33 = Case When D1.KeyField3 Like '%Open%'	and isnull(D1.Field11,'') <> isnull(D2.Field11,'') Then 1 Else 0 End, 
		D1.Field34 = Case When D1.KeyField3 Like '%Closed%'	and isnull(D1.Field12,'') <> isnull(D2.Field12,'') Then 1 Else 0 End 

From DataIOGenericFMLA D1 
 	
	Left JOIN ArchiveDataIOGenericFMLA D2
		On D1.mapJobID = D2.mapJobID
		And D1.KeyField1 = D2.KeyField1
		AND D1.KeyField2 = D2.KeyField2
		and D1.KeyField3 = D2.KeyField3 

	Where D1.mapJobID = @intJobID    
	And D1.mapRecordType = 'D'                                             
	And D1.mapDirectionFlag = 0                                                                                      
	And D1.mapErrorCode Is Null   
	And D1.mapActionCode In ('C','N') 


Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                           
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg     

/******************************************************************
Notes  Update the Changed Records to report required fileds only (Denied and closed without being approved)
*******************************************************************/ 
Set  @varLogMsg = 'Update the Changed Records to report required fileds only (Denied and closed without being approved)' 

Update D1   
	Set 
		D1.Field31 = Case When isnull(D1.Field9,'')  <> isnull(D2.Field9,'')  Then 1 Else 0 End, 
		D1.Field32 = Case When isnull(D1.Field10,'') <> isnull(D2.Field10,'') Then 1 Else 0 End,
		D1.Field33 = Case When isnull(D1.Field11,'') <> isnull(D2.Field11,'') Then 1 Else 0 End, 
		D1.Field34 = Case When isnull(D1.Field12,'') <> isnull(D2.Field12,'') Then 1 Else 0 End 

From DataIOGenericFMLA D1 
 	
	Left JOIN ArchiveDataIOGenericFMLA D2
		On D1.mapJobID = D2.mapJobID
		And D1.KeyField1 = D2.KeyField1
		AND D1.KeyField2 = D2.KeyField2
		and D1.KeyField3 = D2.KeyField3 

	Where D1.mapJobID = @intJobID    
	And D1.mapRecordType = 'D'                                             
	And D1.mapDirectionFlag = 0                                                                                      
	And D1.mapErrorCode Is Null   
	And D1.mapActionCode In ('C','N') 
	And D1.KeyField2 = 'USA-Administrative Leave'
	And D1.Field40 = '005'
	
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                           
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  
                  
/**********************************
Re-Report the RTW Closed Row 
if the open row changes after the RTW was last reported  
***********************************/

Update DataIOGenericFMLA
Set Field34 = 1
Where MapJobId = @intJobID
And KeyField1 in 
	(
	Select Distinct KeyField1
	from DataIOGenericFMLA
	Where MapJobId = @intJobID
		and Keyfield3 Like '%Open%'
		and mapActionCode = 'C'
		and Field12 is not null
		and mapErrorCode is Null
		and (Field31 + Field32 + Field33) > 0
	)
	and KeyField3 Like '%Closed%'
	and mapErrorCode is Null
	and Field12 is not null
	and Field34 = 0

/*****************************************************************************************                       
*****************************************************************************************/    
End        
                                             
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
