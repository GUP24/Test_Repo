Create Procedure stage.sp_CustomTrackChange_Fortive_Workday ( 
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
Authors : Séamus Cunningham                                                                                       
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

/**********************************
only Re-Report the Closed Row of a Re-open 
if the open row changes after the last reported Closed
***********************************/
Set  @varLogMsg = 'Error out Re-Closed with no Change'  

/*
	Select max (mapDataChangeDate) as LastClosedChangeDate, KeyField1, KeyField2, KeyField3, MapJobID, 0 as TrackChange  
	into #TmpOCO
	from ArchiveDataIOGenericFMLAHistory 
	where MapJobID = @intJobID
	and mapArchiveIsDeleted = 1
	and KeyField3 like '%Closed%'
	and mapErrorCode is null
	Group by KeyField1, KeyField2, KeyField3, MapJobID   
*/

	Select max (mapDataChangeDate) as LastClosedChangeDate, KeyField1, KeyField2, KeyField3, MapJobID, 0 as TrackChange  
	into #TmpOCO
	from ArchiveDataIOGenericFMLAHistory 
	where MapJobID = @intJobID
	and mapRecordType = 'D'
	and mapActionCode In ('N','C')
	and mapErrorCode is null
	and KeyField3 like '%Closed%'
	Group by KeyField1, KeyField2, KeyField3, MapJobID   

	Update #TmpOCO
	set TrackChange = 1
	from ArchiveDataIOGenericFMLAHistory AH
	Join #TmpOCO OCO 
		On AH.MapJobID = OCO.MapJobID
		and AH.KeyField1 = OCO.KeyField1
		and AH.mapDataChangeDate >=  OCO.LastClosedChangeDate
	where AH.MapJobID = @intJobID
	and AH.KeyField3 like '%Open%' 
	and mapErrorCode is null
	and mapActioncode is not null 

Update D                         
	Set mapErrorCode = '95',                                                                                      
    Field40 = 95,                                                                     
    Field50 = @varLogMsg    
From DataIOGenericFMLA D  
Join #TmpOCO OCO 
	On  OCO.KeyField1 = D.KeyField1  
    And OCO.KeyField2 = D.KeyField2                                                                               
	And OCO.KeyField3 = D.KeyField3 
	and OCO.TrackChange = 0

Where D.mapJobID = @intJobID                                                                                 
	And D.mapRecordType = 'D'                                             
	And D.mapDirectionFlag = 0                                                                                      
	And D.mapErrorCode Is Null
	And D.mapActionCode Is not Null

Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)                                   
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   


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
Go

Exec dba.stagetodbo
Go