Create Procedure [dbo].[sp_CustomTrackChange_Thomson_Reuters_FML_Payroll_RS] (                                                                                      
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
                                                                                      
Authors : Ray Shannon 25-September-2017                                                                                      
                                                                                      
History : updated 10/24                                                                                     
                                                                                      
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
                                                            
  SET  @intClientID  = 22054    
SET  @intJobID   = 3060                  
  SET  @intJobRunLogID = -1                               
  SET  @intTestMode  = 0                                     
  SET  @intAuditMode  = 0                                        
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
Error out Future Events.  #1                        
Notes: No future dates will be sent.  The begin date of the leave will be sent when it is equal              
to or less than the reporting date.                                                                                    
*************************************************************************/                                                                                       
   Set  @varLogMsg = 'Error out Future Events'                                                                                      
                                                                        
   Update D                         
    Set mapErrorCode = '90',                                                                                      
     Field40 = 90,                                                                     
     Field50 = @varLogMsg                                                                                      
	From DataIOGenericFMLA D                                                                                      
    Where D.mapJobID = @intJobID                                                                                 
     And (ISNULL(CAST (Field9 AS DATE),@runDate) > @runDate OR ISNULL(CAST (Field11 AS DATE),@runDate) > @runDate)
     And D.mapRecordType = 'D'                                             
     And D.mapDirectionFlag = 0                                                                                      
     And D.mapErrorCode Is Null                                                            
     And D.mapActionCode In ('N','C')                                                                                      
                                                                                          
                                                                                    
   Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)                                   
   Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                                                                                                           


/******************************************************************
Check all New Records to see if exist - If so, check what field changes
and if any are different, report that field and update the actioncode to 'C'
else, reset actioncode to blank.
*******************************************************************/                 
Set @varLogMsg = 'Check New Records for Change Status'   
                                                   
UPDATE D1
	SET D1.MapActionCode = 
	Case When IsNull (D1.Field8,'') <> IsNull (D2.Field8,'') THEN 'N'
	When IsNull (D1.Field9,'') <> IsNull (D2.Field9,'') THEN 'C'
	When IsNull (D1.Field10,'') <> IsNull (D2.Field10,'') THEN 'C'
	When IsNull (D1.Field11,'') <> IsNull (D2.Field11,'') THEN 'C'
	When IsNull (D1.Field12,'') <> IsNull (D2.Field12,'') THEN 'C' END
	,Field21 = D2.KeyField1
	FROM DataIOGenericFMLA D1
	
	INNER JOIN ArchiveDataIOGenericFMLA D2
		On D1.mapJobID = D2.mapJobID
		And LEFT(D1.KeyField1,8) = LEFT(D2.KeyField1,8)
		AND D2.KeyField2 not in ('USA-Pending Leave')
		AND D2.KeyField1 = (Select MAX(D3.KeyField1) FROM ArchiveDataIOGenericFMLA D3
		WHERE D1.mapJobID = D3.mapJobID
		And LEFT(D1.KeyField1,8) = LEFT(D3.KeyField1,8))


	WHERE D1.mapJobID = @intJobID
		And D1.mapClientID = @intClientID
		And D1.mapRecordType = 'D'
		And D1.mapDirectionFlag = 0
		And D1.mapErrorCode Is Null
		And D2.mapErrorCode Is Null
		And D1.mapActionCode IN ('N')
                                                                              
    
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                                                                                          
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   


/*************************************************************************                                      
Update MapErrorCode for UnPaid Parental Leave when Paid Parental is 
approved on the same file
*************************************************************************/                                                                                       
   Set  @varLogMsg = 'Error Out UnPaid Parental Leave when Paid Parental is approved'                                                                                      
                                                             
	UPDATE DUP
	SET MapErrorCode = '91'
	FROM DataIOGenericFMLA DP
	
	INNER JOIN DataIOGenericFMLA DUP
		ON DP.mapJobID = DUP.mapJobID
		AND DP.KeyField1 = DUP.KeyField1
		AND DUP.KeyField2 = 'USA-Unpaid Parental Leave'
		AND ISNULL(DP.field2,'')  = ISNULL(DUP.field2,'')
		--AND ISNULL(DP.field6,'')  = ISNULL(DUP.field6,'')
		AND ISNULL(DP.field9,'')  = ISNULL(DUP.field9,'')
		AND ISNULL(DP.field10,'') = ISNULL(DUP.field10,'')
		AND ISNULL(DP.field11,'') = ISNULL(DUP.field11,'')

	WHERE DP.mapJobID = @intJobID
		And DP.mapClientID = @intClientID
		And DP.mapRecordType = 'D'
		And DP.mapDirectionFlag = 0
		And DP.mapErrorCode Is Null
		And DUP.mapErrorCode Is Null
		And DP.mapActionCode iN ('N','C')
		And DUP.mapActionCode iN ('N','C')
		And DP.KeyField2 = 'USA-Parental Leave'
				

	Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)                                   
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
	
/*************************************************************************                                      
Update MapErrorCode for UnPaid Guild Parental Leave when Guild Parental is 
approved on the same file
*************************************************************************/                                                                                       
   Set  @varLogMsg = 'Error Out UnPaid Guild Parental Leave when Guild Parental is approved on the same file'                                                                                      
                                                             
	UPDATE DUP
	SET MapErrorCode = '92'
	FROM DataIOGenericFMLA DP
	
	INNER JOIN DataIOGenericFMLA DUP
		ON DP.mapJobID = DUP.mapJobID
		AND DP.KeyField1 = DUP.KeyField1
		AND DUP.KeyField2 = 'USA-Unpaid Guild Parental Leave'
		AND ISNULL(DP.field2,'')  = ISNULL(DUP.field2,'')
		--AND ISNULL(DP.field6,'')  = ISNULL(DUP.field6,'')
		AND ISNULL(DP.field9,'')  = ISNULL(DUP.field9,'')
		AND ISNULL(DP.field10,'') = ISNULL(DUP.field10,'')
		AND ISNULL(DP.field11,'') = ISNULL(DUP.field11,'')

	WHERE DP.mapJobID = @intJobID
		And DP.mapClientID = @intClientID
		And DP.mapRecordType = 'D'
		And DP.mapDirectionFlag = 0
		And DP.mapErrorCode Is Null
		And DUP.mapErrorCode Is Null
		And DP.mapActionCode iN ('N','C')
		And DUP.mapActionCode iN ('N','C')
		And DP.KeyField2 = 'USA-Guild Parental Leave'
				

	Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)                                   
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
		   
/*************************************************************************                                      
Update MapErrorCode for UnPaid Guild Parental Leave when Guild Parental is 
approved on the same file
*************************************************************************/                                                                                       
 Set  @varLogMsg = 'Error Out UnPaid Military when Paid Military is approved on the same file'                                                                                      
		
		                      
	UPDATE DUP
	SET MapErrorCode = '93'
	FROM DataIOGenericFMLA DP
	
	INNER JOIN DataIOGenericFMLA DUP
		ON DP.mapJobID = DUP.mapJobID
		AND DP.KeyField1 = DUP.KeyField1
		AND DUP.KeyField2 = 'USA-Military Unpaid'
		AND ISNULL(DP.field2,'')  = ISNULL(DUP.field2,'')
		--AND ISNULL(DP.field6,'')  = ISNULL(DUP.field6,'')
		AND ISNULL(DP.field9,'')  = ISNULL(DUP.field9,'')
		AND ISNULL(DP.field10,'') = ISNULL(DUP.field10,'')
		AND ISNULL(DP.field11,'') = ISNULL(DUP.field11,'')

	WHERE DP.mapJobID = @intJobID
		And DP.mapClientID = @intClientID
		And DP.mapRecordType = 'D'
		And DP.mapDirectionFlag = 0
		And DP.mapErrorCode Is Null
		And DUP.mapErrorCode Is Null
		And DP.mapActionCode iN ('N','C')
		And DUP.mapActionCode iN ('N','C')
		And DP.KeyField2 = 'USA-Military'
				

	Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)                                   
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


/******************************************************************          
Notes  Error out Pending record on previously approved records     
*******************************************************************/         
	Set @varLogMsg = 'Error out Pending record on previously approved records'  

	Update D2                         
     Set D2.mapErrorCode = '94'                                                                                                                                                    
		 From DataIOGenericFMLA D1
	 inner join DataIOGenericFMLA D2
		On D1.mapJobID = D2.mapJobID
		And LEFT(D1.KeyField1,8) = LEFT(D2.KeyField1,8)
		And D1.Field1 = D2.Field1
		And D1.Field2 = D2.Field2
		And D1.Field3 = D2.Field3
		And D1.Field4 = D2.Field4
		And D1.Field5 = D2.Field5
		And D1.Field7 = D2.Field7
		And D1.Field13 = D2.Field13
 
	 Where D1.mapJobID = @intJobID                                                                                                                                                                      
		And D1.mapRecordType = 'D'       
		And (D1.mapErrorCode Is Null or D1.mapErrorCode = '88')
		And D1.mapActionCode in ('N','C','RC')      
		And D2.KeyField2 = 'USA-Pending Leave'
		And D1.KeyField2 != 'USA-Pending Leave'                                                       
                                                                                    
   Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)                                   
   Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/*************************************************************************                                      
Error out LTD records that have been previously reported. We only handle new LTD
records once, then TR handle all other dealings with that leave seperately.
*************************************************************************/                                                                                       
   Set  @varLogMsg = 'Error Out UnPaid Parental Leave when Paid Parental is approved'                                                                                      
                                                             
	UPDATE D
	SET MapErrorCode = '96'
	FROM DataIOGenericFMLA D
	WHERE D.mapJobID = @intJobID
		And D.mapClientID = @intClientID
		And D.mapRecordType = 'D'
		And D.mapDirectionFlag = 0
		And D.mapActionCode IN ('C')
		And D.KeyField2 = 'USA-Long Term Disability'
				

	Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)                                   
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/*************************************************************************                                      
Update MapActionCodes for Field1  
*************************************************************************/  
     
   Set  @varLogMsg = 'Update Field1 for mapActionCodes'                                                                                      
                     
   Update D                         
    Set field1 =
	CASE 
		WHEN D.mapActionCode In ('N') THEN 'A'
		WHEN D.mapActionCode In ('C') THEN 'C' 
		ELSE ''
	END                                                                                                                                                                          
	From DataIOGenericFMLA D                                                                                      
    Where D.mapJobID = @intJobID      
And D.mapRecordType = 'D'          
     And D.mapDirectionFlag = 0                                
     And D.mapErrorCode Is Null 
	 AND D.mapActionCode in ('N','C')
	 And D.Field1 is null 
                                                      
   Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)                     
   Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  



/*************************************************************************                                      
Note: This code Set Field20 for New Records                                                                                                                                                                   
*************************************************************************/                                                                                       
   Set  @varLogMsg = 'Set Field20 for New Records'                                            
                                                                        
   Update D                         
    Set field20 = CASE WHEN D.KeyField2 like 'USA-Pending Leave' THEN 0
				       ELSE 1
				  END,
		Field22 = 'update 1'
			                                                                                                                                                   
	From DataIOGenericFMLA D                                                                                    
    Where D.mapJobID = @intJobID                                                                                                                                                                         
		And D.mapRecordType = 'D'                      
		And D.mapDirectionFlag = 0    
		--And D.mapErrorCode Is Null
		AND D.mapActionCode in ('N')
		And D.Field21 is null								-- Added for Dash increment issue
		And D.Field20 = 0

   Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)                                   
   Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


/*****************************************************************************************
Set Field20 for New ActionCodes whose reason changed
*****************************************************************************************/   

 Set  @varLogMsg = 'Set Field20 for New ActionCodes whose reason changed'   
   	
	Update D                         
     Set D.field20 = A.Field20 + 1,
		 Field23 = 'update 2'  

	 From DataIOGenericFMLA D
	 Inner Join DataIOGenericFMLA A
	  On A.mapJobId = D.mapJobId
	  And D.mapRecordType = A.mapRecordType
	  And LEFT(A.KeyField1,charIndex('-',A.KeyField1)-1) = LEFT(D.KeyField1,charIndex('-',D.KeyField1)-1)
	  

    Where
	D.mapJobID = @intJobID
	And D.mapRecordType = 'D'
	And D.mapDirectionFlag = 0
	And D.mapErrorCode is null
	And CAST(D.Field10 as DATE) > CAST(A.Field10 as DATE)
	And A.mapErrorCode is null
	And D.mapActionCode = 'N'
	And A.mapActionCode = 'N'
	And A.KeyField2 != D.KeyField2
      	
   Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)    
   Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

--**************************************************************************************************

create table #PossibleDuplicatesStep1
(
      mapActionCode varchar(10),
      Field6 varchar(255),
	  Field20 varchar(255)
)

create table #PossibleDuplicatesStep2
(
      mapActionCode varchar(10),
      Field6 varchar(255),
	  Field20 varchar(255)
)

insert into #PossibleDuplicatesStep1
select mapActionCode, Field6, field20
from DataIOGenericFMLA
where mapjobid = @intJobID
and mapActionCode in ('N','T')

insert into #PossibleDuplicatesStep2
select nRecord.mapActionCode, nRecord.Field6, tRecord.field20
from #PossibleDuplicatesStep1 nRecord
      inner join #PossibleDuplicatesStep1 tRecord
    on nRecord.Field6 = tRecord.Field6
         and tRecord.mapActionCode = 'T'
where nRecord.mapActionCode = 'N'

update DataIOGenericFMLA
set field20 = #PossibleDuplicatesStep2.field20 + 1,
	Field24 = 'update 3'
from DataIOGenericFMLA
	inner join #PossibleDuplicatesStep2
		on DataIOGenericFMLA.Field6 = #PossibleDuplicatesStep2.Field6
and DataIOGenericFMLA.mapjobid = @intJobID
and DataIOGenericFMLA.mapActionCode = 'N'
and DataIOGenericFMLA.Field23 is null

--******************************************************************************************
   Set  @varLogMsg = 'Set Field20 for New ActionCodes whose reason changed'   
   	
	Update D                         
     Set D.field20 = A.Field20 + 1,
		 Field25 = 'update 4'

	 From DataIOGenericFMLA D
	 Inner Join ArchiveDataIOGenericFMLA A
	  On A.mapJobId = D.mapJobId
	  And D.mapRecordType = A.mapRecordType
	  And LEFT(A.KeyField1,charIndex('-',A.KeyField1)-1) = LEFT(D.KeyField1,charIndex('-',D.KeyField1)-1)

    Where
	D.mapJobID = @intJobID
	And D.mapRecordType = 'D'
	And D.mapDirectionFlag = 0
	And D.mapErrorCode is null
	And A.mapErrorCode is null
	And ISNull(D.mapActionCode,'N') in ('N')
	And ISNULL(A.mapActionCode,'N') not in ('T')
	And D.Field21 is not null								
   
   Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)    
   Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

--******************************************************************************************

   Set  @varLogMsg = 'Set Field20 for ChangeRecords'   
   	
	Update D                         
     Set D.field20 = A.Field20 + CASE WHEN IsNull (D.KeyField2,'') <> IsNull (A.KeyField2,'') THEN 1 Else 0 
								 END,
		D.Field26 = 'update 5'

	 From DataIOGenericFMLA D
	 --Inner Join ArchiveDataIOGenericFMLA A -- commented out 01/29
	 Inner Join ArchiveDataIOGenericFMLAHistory A -- added 01/29
	  On A.mapJobId = D.mapJobId
	  And D.mapRecordType = A.mapRecordType
	  And CASE	WHEN CHARINDEX('-',A.KeyField1) > 0 THEN LEFT(A.KeyField1,charIndex('-',A.KeyField1)-1) ELSE A.KeyField1 END = CASE	WHEN CHARINDEX('-',D.KeyField1) > 0 THEN LEFT(D.KeyField1,charIndex('-',D.KeyField1)-1) ELSE D.KeyField1 END

    Where
	D.mapJobID = @intJobID
	And D.mapRecordType = 'D'
	And D.mapDirectionFlag = 0
	And D.mapErrorCode is null
	And A.mapErrorCode is null
	And D.mapActionCode = 'C'
	--AND D.KeyField1 = A.KeyField1 -- added 01/29
	AND D.KeyField2 = A.KeyField2
	--And D.Field21 is not null

      	
   
   Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)    
   Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

--********************************************************************************************************	


   Set  @varLogMsg = 'Set Field20 for Blank Archive'   
   	
	Update D                         
     Set D.field20 = A.Field20 + CASE WHEN IsNull (D.KeyField2,'') <> IsNull (A.KeyField2,'') THEN 1 Else 0 
								 END,
		D.Field27 = 'update 6'

	 From DataIOGenericFMLA D
	 Inner Join ArchiveDataIOGenericFMLAHistory A
	  On A.mapJobId = D.mapJobId
	  And D.mapRecordType = A.mapRecordType
	  And CASE	WHEN CHARINDEX('-',A.KeyField1) > 0 THEN LEFT(A.KeyField1,charIndex('-',A.KeyField1)-1) ELSE A.KeyField1 END = CASE	WHEN CHARINDEX('-',D.KeyField1) > 0 THEN LEFT(D.KeyField1,charIndex('-',D.KeyField1)-1) ELSE D.KeyField1 END

    Where
	D.mapJobID = @intJobID
	And D.mapRecordType = 'D'
	And D.mapDirectionFlag = 0
	And D.mapErrorCode is null
	And A.mapErrorCode is null
	And D.mapActionCode = 'C'
	And D.Field21 is null								-- Added for Dash increment issue
      	
   
   Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)    
   Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

--********************************************************************************************************	
 
  Set  @varLogMsg = 'Set Field6 to new appended value'
   
    Exec sp_mapGetDBRegValue @intClientID,                                                                                       
         @intJobID,                                                          
         'Leave_Dash_On',                                                                                      
         @vcRegValue OUTPUT                                                               
                                                                                                
   If (@vcRegValue = 1)                                                                           
    Begin 
			Set  @varLogMsg = 'Set Field6 to new appended value'                                                                                     
				Update D                         
				Set D.Field6 = D.Field6 + '-' + D.Field20, D.Field26 = 'update6'                                                                                                                                           
				From DataIOGenericFMLA D
				Where
				D.mapJobID = @intJobID
				And D.mapRecordType = 'D'
				And D.mapDirectionFlag = 0
				And D.mapErrorCode is Null
				And D.mapActionCode in ('C','N') 
		
			Set @vcRegValue = NULL 
			Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)                                   
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                                                  
    End                                                                                      
   Else                                                                                      
    Begin
			 Set @vcRegValue = NULL                                                                                       
			 Set  @varLogMsg = 'Dash is not added to Field6'

			 Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)                                   
			 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                                                       
    End                                                                                  

/******************************************************************
Notes  Add a record to file if an Add record is sent for the first 
time with a Confirmed RTWDate
*******************************************************************/                 
Set @varLogMsg = 'Add new record if first leave sent has a CRTW Date'   
                                                   
                                                         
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
 Field4,						-- EMPLOYEE FIRST   (Field4)
 Field5,                        -- WORK STATE    (Field5)                                         
 Field6,                        -- LEAVE_ID     (Field6)                                                                                                
 Field7,                        -- LEAVE_TYPE   (Field7)                                                                    
 Field8,						-- LEAVE OF ABSENCE TYPE  (Field8)                                         
 Field9,                        -- FIRST DAY OF LEAVE   (Field9)                                                                                                
 Field10,                       -- LESTIMATED LAST DATE OF LEAVE (Field10)                
 Field11,						-- LAST DAY WORKED   (Field11)  
 Field12,						-- CONFIRMED RTW DATE    (Field12)    
 Field13,                       -- STATUS     (Field13)            
 Field14,                       -- REDUCED HOURS   (Field14) 
 Field15,                       -- WORK RELATED INDICATOR   (Field15)   
 Field20						-- Leave Change Count (Field20)	                                                                  
               
 )                                                                                               
SELECT DISTINCT
  @intJobID														-- mapJobID                                   
 ,@intJobRunLogID												-- mapJobRunLogID                                                                      
 ,0																-- mapDirectionFlag                                                        
 ,3																-- mapSystemID                 
 ,@intClientID													-- mapClientID
 ,'D'															-- mapRecordType                                                                  
 ,D.mapActionCode												-- mapActionCode 
 ,D.mapErrorCode												-- mapErrorCode  
 ,'CRTW' + D.KeyField1											-- KeyField1                                       
 ,D.KeyField2													-- KeyField2                 
 ,@intJobRunLogID												-- KeyField3                                      
 ,'A'															-- ADD/CORRECT					(Field1)                                                                  
 ,D.Field2														-- EMPLOYEE ID					(Field2)                                    
 ,D.Field3														-- EMPLOYEE LAST				(Field3)
 ,D.Field4														-- EMPLOYEE FIRST  				(Field4)
 ,D.Field5														-- WORK STATE					(Field5)
 ,D.Field6														-- LEAVE_ID 'CLAIMID'			(Field6)      
 ,D.Field7
 ,D.Field8
 ,D.Field9
 ,D.Field10
 ,D.Field11
 ,null															-- Confirmed RTWDate			(Field12)
 ,D.Field13
 ,D.Field14
 ,D.Field15
 ,D.Field20

From DataIOGenericFMLA D
Where
	D.mapJobID = @intJobID
	And D.mapRecordType = 'D'
	And D.mapDirectionFlag = 0
	And D.mapErrorCode Is Null
	And D.mapActionCode = 'N'
	And D.Field12 is not null
	And KeyField2 not in ('USA-Pending Leave','USA-Long Term Disability','USA-Long Term Disability Partial Return to work beginning week 27','USA-Long Term Disability Partial Return','USA-Administrative Leave')
	AND Not Exists (Select * From ArchiveDataIOGenericFMLA FD2                                        
		Where FD2.mapJobID = D.mapJobID 
		And FD2.mapRecordType = 'D'              
		AND LEFT(FD2.KeyField1,charIndex('-',FD2.KeyField1)-1) = LEFT(D.KeyField1,charIndex('-',D.KeyField1)-1)
		AND FD2.KeyField2 = D.Keyfield2                 
		AND FD2.Field12 is null
		AND FD2. mapActionCode In ('N','RC','RTW'))


   

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                       
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
   
/******************************************************************
Notes  Update the Changed Records to report required fileds only
*******************************************************************/                 
Set @varLogMsg = 'Update the Changed Records to report required fields for Confirmed RTWDate'      
                                                                                                                            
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
 Field1,                        -- ADD/CORRECT				(Field1)                      
 Field2,                        -- EMPLOYEE ID				(Field2)                                                        
 Field3,                        -- EMPLOYEE LAST			(Field3)     
 Field4,                        -- EMPLOYEE FIRST			(Field4)
 Field5,                        -- WORK STATE   			(Field4)                                                                                     
 Field6,                        -- LEAVE_ID					(Field6)                                                                                                
 Field7,                        -- LEAVE_TYPE				(Field7)       
 Field8,                        -- LEAVE OF ABSENCE TYPE	(Field8)                                         
 Field9, -- FIRST DAY OF LEAVE		(Field9)                                                                                                
 Field10,                       -- LESTIMATED LAST DATE OF LEAVE (Field10)           
 Field11,                       -- LAST DAY WORKED			(Field11)                                         
 Field12,						-- CONFIRMED RTW DATE		(Field12)                               
 Field13,                       -- STATUS					(Field13)                                   
 Field14,                       -- REDUCED HOURS			(Field14) 
 Field15,                       -- WORK RELATED INDICATOR   (Field15)   
 Field20,						-- Leave Change Count (Field20)
 Field21
               
 )                                                                                               
SELECT DISTINCT
  @intJobID														-- mapJobID                                   
 ,@intJobRunLogID												-- mapJobRunLogID                                                                      
 ,0																-- mapDirectionFlag   
 ,3																-- mapSystemID                                                                                 
 ,@intClientID													-- mapClientID
 ,'D'															-- mapRecordType     
 ,'RTW'															-- mapActionCode 
 ,'88'															-- mapErrorCode                   
 ,'RTW' + D.KeyField1											-- KeyField1                                       
 ,D.KeyField2													-- KeyField2                              
 ,@intJobRunLogID												-- KeyField3   
 ,CASE 
	WHEN (A.Field12 is not null AND (A.Field12 <> D.Field12)) THEN 'C'
	ELSE 'A' END												-- ADD/CORRECT					(Field1)    
 ,D.Field2														-- EMPLOYEE ID					(Field2)
 ,D.Field3 														-- EMPLOYEE LAST				(Field3)
 ,D.Field4														-- EMPLOYEE FIRST				(Field4)
 ,D.Field5													    -- WORK STATE					(Field5)                  
 ,D.Field6														-- LEAVE_ID 'CLAIMID'			(Field6)
 ,D.Field7														-- LEAVE_TYPE					(Field7) 
 ,D.Field8   													-- LEAVE OF ABSENCE TYPE		(Field8)
 ,''															-- FIRST DAY OF LEAVE			(Field9) 
 ,''															-- LESTIMATED LAST DATE OF LEAVE(Field10) 
 ,''															-- LAST DAY WORKED				(Field11)      
 ,D.Field12														-- CONFIRMED RTW DATE			(Field12)
 ,D.Field13														-- STATUS						(Field13)
 ,D.Field14														-- REDUCED HOURS				(Field14) 
 ,D.Field15														-- WORK RELATED INDICATOR		(Field15)
 ,D.Field20														-- Leave Change Count           (Field20)
 ,D.Field21

From DataIOGenericFMLA D
	Inner Join ArchiveDataIOGenericFMLA A
	On           A.mapJobId = D.mapJobId
	And          D.mapRecordType = A.mapRecordType
	And			 A.KeyField1 = ISNULL(D.Field21,D.KeyField1)
	And          A.KeyField3 = D.KeyField3
	And 		 D.Field10 = 
				(SELECT MAX(CAST (Field10 as DATE)) from DataIOGenericFMLA C2
				Where C2.mapJobID = @intJobID
					AND C2.mapErrorCode is null
					AND C2.mapActionCode in ('C')
					AND C2.mapRecordType in ('D')
					AND	LEFT(C2.KeyField1,charIndex('-',C2.KeyField1)-1) = LEFT(D.KeyField1,charIndex('-',D.KeyField1)-1)  --#1 replace 
					AND C2.Field2 = D.Field2)
Where
	D.mapJobID = @intJobID
	And D.mapRecordType = 'D'
	And D.mapDirectionFlag = 0
	And D.mapErrorCode Is Null
	And D.mapActionCode = 'C'
	And D.Field12 is not null 
	And D.Field7 in ('I','C','R')-- CASE WHEN D.KeyField2 like '%Intermittent%' THEN 'I' Else 'C' END 
	And Cast(D.Field12 AS DATETIME) <=  Convert(VarChar(10),Cast(@RunDate AS DATETIME),101)
 
	                                                                               
                                                                                                      
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                           
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg     
    

/******************************************************************
Notes  Update the Changed Records to report required fileds only
*******************************************************************/                 
Set @varLogMsg = 'Update the Changed Records to report required fields only'   
                                                   
                                                         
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
 Field3,						-- EMPLOYEE LAST (Field3) 
 Field4,						-- EMPLOYEE FIRST   (Field4)
 Field5,             -- WORK STATE   (Field5)  
Field6,							-- LEAVE_ID     (Field6)                                                                          
 Field7,                      -- LEAVE_TYPE  (Field7)         
 Field8,						-- LEAVE OF ABSENCE TYPE  (Field8)                                         
 Field9,                        -- FIRST DAY OF LEAVE   (Field9)                                                                                                
 Field10,                       -- LESTIMATED LAST DATE OF LEAVE (Field10)                                                                                                
 Field11,						-- LAST DAY WORKED   (Field11)                                                            
 Field12,						-- CONFIRMED RTW DATE    (Field12)                                          
 Field13,						-- STATUS     (Field13)                       
Field14,						-- REDUCED HOURS   (Field14) 
 Field15,                       -- WORK RELATED INDICATOR   (Field15)   
 Field20						-- Leave Change Count (Field20)	                                                                  
               
 )                         
SELECT DISTINCT
  @intJobID														-- mapJobID                                   
 ,@intJobRunLogID												-- mapJobRunLogID             
 ,0																-- mapDirectionFlag             
 ,3																-- mapSystemID                                                                                 
 ,@intClientID													-- mapClientID
 ,'D'															-- mapRecordType                                                                  
 ,'RC'															-- mapActionCode 
 ,'88'															-- mapErrorCode  
 ,'RC' + D.KeyField1											-- KeyField1                                       
 ,D.KeyField2													-- KeyField2                              
 ,@intJobRunLogID												-- KeyField3                                      
 ,D.Field1														-- ADD/CORRECT					(Field1)                                     
 ,D.Field2														-- EMPLOYEE ID					(Field2)  
 ,D.Field3														-- EMPLOYEE LAST				(Field3)
 ,D.Field4														-- EMPLOYEE FIRST				(Field4)
 ,D.Field5														-- WORK STATE					(Field5)
 ,D.Field6														-- LEAVE_ID 'CLAIMID'			(Field6)      
 ,D.Field7
 ,D.Field8
 ,Case	When IsNull (CAST(D.Field9 as DATE),'') < IsNull (CAST(A.Field9 as DATE),'') Then IsNull(D.Field9,'')
		When IsNull (CAST(D.Field9 as DATE),'') > IsNull (CAST(A.Field9 as DATE),'') AND D.KeyField1 like '%-1' Then IsNull(D.Field9,'')
		Else ''
 End
 
 ,Case	When IsNull (CAST(D.Field10 as DATE),'') > IsNull (CAST(A.Field10 as DATE),'')  Then IsNull(D.Field10,'')
		When IsNull (CAST(D.Field10 as DATE),'') < IsNull (CAST(A.Field10 as DATE),'') AND (D.KeyField1 like '%-1') Then IsNull(D.Field10,'')
		When IsNull (CAST(D.Field10 as DATE),'') < IsNull (CAST(A.Field10 as DATE),'')  AND (D.KeyField1 = (select MAX(D2.KeyField1)
							FROM DataIOGenericFMLA D2
							Where D2.KeyField2 = D.KeyField2 
							AND D2.Field2 = D.Field2
							AND D2.mapErrorCode is null
							AND LEFT(D.KeyField1,charIndex('-',D.KeyField1)-1) = LEFT(D2.KeyField1,charIndex('-',D2.KeyField1)-1))) Then IsNull(D.Field10,'')
		--AND (select Max(PeriodID) from DataIOFMLLeave where mapJobID = @intJobID and eventID =  LEFT(D.KeyField1,charIndex('-',D.KeyField1)-1)) = 1 Then IsNull(D.Field10,'')

		Else '' End
 
 ,Case When IsNull (CAST(D.Field11 as DATE),'') <> IsNull (CAST(A.Field11 as DATE),'') Then IsNull(D.Field11,'')  Else '' End
 ,''
 ,D.Field13
 ,D.Field14
 ,D.Field15
 ,D.Field20

From DataIOGenericFMLA D
	Inner Join ArchiveDataIOGenericFMLA A
	On A.mapJobId = D.mapJobId
	And D.mapRecordType = A.mapRecordType
	And A.KeyField1 = ISNULL(D.Field21,D.KeyField1)
	And A.KeyField2 = D.KeyField2
	And A.KeyField3 = D.KeyField3

Where
	D.mapJobID = @intJobID
	And D.mapRecordType = 'D'
	And D.mapDirectionFlag = 0
	And D.mapErrorCode Is Null
	And D.mapActionCode = 'C'
	AND NOT Exists
		(select * from ArchiveDataIOGenericFMLAHistory ARC where ARC.mapJobID = @intJobID and ARC.mapActionCode = 'RTW' And LEFT(D.KeyField1,charIndex('-',D.KeyField1)-1) = LEFT(ARC.KeyField1,charIndex('-',ARC.KeyField1)-1)  
		and CAST(D.Field10 as date) > CAST(ARC.Field12 as date))        --#2 Replace                                                                        
                   
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                                                                                               
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg     


/******************************************************************
Notes  Update the New Reopen Records to report required fileds only
*******************************************************************/                 
Set @varLogMsg = 'Update the New Reopen Records to report required fields only'   
                                                   
                                                         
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
 Field3,						-- EMPLOYEE LAST (Field3) 
 Field4,						-- EMPLOYEE FIRST   (Field4)
 Field5,             -- WORK STATE   (Field5)  
Field6,							-- LEAVE_ID     (Field6)                                                                                                
 Field7,                        -- LEAVE_TYPE  (Field7)         
 Field8,						-- LEAVE OF ABSENCE TYPE  (Field8)                                         
 Field9,                        -- FIRST DAY OF LEAVE   (Field9)                                                                                                
 Field10,                       -- LESTIMATED LAST DATE OF LEAVE (Field10)                                                                                                
 Field11,						-- LAST DAY WORKED   (Field11)                                                            
 Field12,						-- CONFIRMED RTW DATE    (Field12)                                          
 Field13,						-- STATUS     (Field13)                       
Field14,						-- REDUCED HOURS   (Field14) 
 Field15,                       -- WORK RELATED INDICATOR   (Field15)   
 Field20						-- Leave Change Count (Field20)	                                                                  
               
 )                         
SELECT DISTINCT
  @intJobID														-- mapJobID                                   
 ,@intJobRunLogID												-- mapJobRunLogID             
 ,0																-- mapDirectionFlag             
 ,3																-- mapSystemID                                                                                 
 ,@intClientID													-- mapClientID
 , 'D'															-- mapRecordType        
 ,'RC'															-- mapActionCode 
 ,'88'															-- mapErrorCode  
 ,'RO' + D.KeyField1											-- KeyField1                                       
 ,D.KeyField2													-- KeyField2          
 ,@intJobRunLogID												-- KeyField3                
 ,'A'														-- ADD/CORRECT					(Field1)                                     
 ,D.Field2														-- EMPLOYEE ID					(Field2)  
 ,D.Field3														-- EMPLOYEE LAST				(Field3)
 ,D.Field4														-- EMPLOYEE FIRST				(Field4)
 ,D.Field5														-- WORK STATE					(Field5)
 ,D.Field6														-- LEAVE_ID 'CLAIMID'			(Field6)      
 ,D.Field7
 ,D.Field8
 ,Convert(VarChar(10),Cast(LV.BeginDate AS DATETIME),101) 
 ,Convert(VarChar(10),Cast(LV.EndDate AS DATETIME),101)
 ,D.Field11
 ,''
 ,D.Field13
 ,D.Field14
 ,D.Field15
 ,D.Field20

From DataIOGenericFMLA D
	Inner Join ArchiveDataIOGenericFMLAHistory A   -- Repen Issue change 05/08
	On A.mapJobId = D.mapJobId
	And D.mapRecordType = A.mapRecordType
	And A.KeyField1 = ISNULL(D.Field21,D.KeyField1)
	And A.KeyField2 = D.KeyField2
	And A.KeyField3 = D.KeyField3

	Inner Join DataIOFmlLeave LV
	 on LV.mapJobID = D.mapJobID
	 AND LV.eventId = D.Field6
	 And LV.PeriodID = (select MAX(PeriodID) from DataIOFmlLeave where mapJobID = @intJobID and eventID = D.Field6)

Where
	D.mapJobID = @intJobID
	And D.mapRecordType = 'D'
	And D.mapDirectionFlag = 0
	And D.mapErrorCode Is Null
	And D.mapActionCode = 'C'
	And ISNULL(A.Field12,'') != '' 
	AND Exists
		(select * from ArchiveDataIOGenericFMLAHistory ARC where ARC.mapJobID = @intJobID and ARC.mapActionCode = 'RTW' And LEFT(D.KeyField1,charIndex('-',D.KeyField1)-1) = REPLACE(LEFT(ARC.KeyField1,charIndex('-',ARC.KeyField1)-1),'RTW','')
		and CAST(LV.BeginDate as date) > CAST(ARC.Field12 as date))        --#2 Replace
	                                                                  
                   
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                                                                                               
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


--/******************************************************************
--Notes  Update the Changed Records to report required fileds only
--on a new correct period after a confirmed RTD (RE-Open)
--*******************************************************************/                 
--Set @varLogMsg = 'Update the Changed Records to report required fields only'   
                                                   
                                                         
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
-- Field22,                                             
-- Field1,                        -- ADD/CORRECT  (Field1)        
-- Field2,                    -- EMPLOYEE ID   (Field2)                                       
-- Field3,						-- EMPLOYEE LAST (Field3) 
-- Field4,						-- EMPLOYEE FIRST   (Field4)
-- Field5,                        -- WORK STATE   (Field5)  
-- Field6,						-- LEAVE_ID     (Field6)                                                   
-- Field7,               -- LEAVE_TYPE  (Field7)       
-- Field8,						-- LEAVE OF ABSENCE TYPE  (Field8)             
-- Field9,                        -- FIRST DAY OF LEAVE (Field9)                                            
-- Field10,            -- LESTIMATED LAST DATE OF LEAVE (Field10)                                                                                                
-- Field11,						-- LAST DAY WORKED   (Field11)                                                            
-- Field12,						-- CONFIRMED RTW DATE    (Field12)                                          
-- Field13,						-- STATUS     (Field13)                       
-- Field14,						-- REDUCED HOURS   (Field14) 
-- Field15,                       -- WORK RELATED INDICATOR   (Field15)   
-- Field20						-- Leave Change Count (Field20)	                                                                  
               
-- )                                                                                               
--SELECT DISTINCT
--  @intJobID														-- mapJobID                                   
-- ,@intJobRunLogID												-- mapJobRunLogID                                                                      
-- ,0																-- mapDirectionFlag           
-- ,3																-- mapSystemID                                                                             
-- ,@intClientID													-- mapClientID
-- ,'D'															-- mapRecordType                                                                  
-- ,'RA'															-- mapActionCode 
-- ,'88'															-- mapErrorCode  
-- ,'RA' + D.KeyField1											-- KeyField1                                       
-- ,D.KeyField2													-- KeyField2                              
-- ,@intJobRunLogID												-- KeyField3
-- ,CAST(LEFT(A.Field6,1) as int) + 1                             -- Field22 
-- ,'A'															-- ADD/CORRECT					(Field1)                                                                  
-- ,D.Field2														-- EMPLOYEE ID					(Field2)  
-- ,D.Field3														-- EMPLOYEE LAST				(Field3)
-- ,D.Field4														-- EMPLOYEE FIRST				(Field4)
-- ,D.Field5														-- WORK STATE					(Field5)
-- ,LEFT(D.Field6,charIndex('-',D.Field6)-1) + '-' +  cast((LEFT(D.Field6,1) + 1) as varchar)  	-- LEAVE_ID 'CLAIMID'			(Field6)    
-- ,D.Field7
-- ,D.Field8
-- ,D.Field9
-- ,D.Field10 
-- ,D.Field11 
-- ,A.Field12
-- ,D.Field13
-- ,D.Field14
-- ,D.Field15
-- ,D.Field21

--From DataIOGenericFMLA D
--	Inner Join ArchiveDataIOGenericFMLA A
--	On A.mapJobId = D.mapJobId
--	And D.mapRecordType = A.mapRecordType
--	And A.KeyField1 = ISNULL(D.Field21,D.KeyField1)
--	And A.KeyField2 = D.KeyField2
--	And A.KeyField3 = D.KeyField3

--Where
--	D.mapJobID = @intJobID
--	And D.mapRecordType = 'D'
--	And D.mapDirectionFlag = 0
--	And D.mapErrorCode Is Null
--	And D.mapActionCode = 'C'
--		AND Exists
--		(select * from ArchiveDataIOGenericFMLAHistory ARC where ARC.mapJobID = @intJobID and ARC.mapActionCode = 'RTW' And LEFT(D.Field6,charIndex('-',D.Field6)-1) = LEFT(ARC.Field6,charIndex('-',ARC.Field6)-1)  
--		and CAST(D.Field10 as date) > CAST(ARC.Field12 as date))
                   
--Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                               
--Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg     




--/******************************************************************
--Notes  Update the Changed Records to report required fileds only
--on a new correct period after a confirmed RTD (RE-Open)
--*******************************************************************/    
--Set @varLogMsg = 'Update the Changed Records to report required fields only'   
                          
                       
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
-- Field22,                                             
-- Field1,                        -- ADD/CORRECT  (Field1)        
-- Field2,                    -- EMPLOYEE ID   (Field2)                                       
-- Field3,						-- EMPLOYEE LAST (Field3) 
-- Field4,						-- EMPLOYEE FIRST   (Field4)
-- Field5,                        -- WORK STATE   (Field5)  
-- Field6,						-- LEAVE_ID     (Field6)          
-- Field7,                        -- LEAVE_TYPE  (Field7)         
-- Field8,						-- LEAVE OF ABSENCE TYPE  (Field8)                                         
-- Field9,                        -- FIRST DAY OF LEAVE   (Field9)                                                                                                
-- Field10,                       -- LESTIMATED LAST DATE OF LEAVE (Field10)                                                                                                
-- Field11,						-- LAST DAY WORKED   (Field11)                                                            
-- Field12,						-- CONFIRMED RTW DATE    (Field12)                                          
-- Field13,						-- STATUS     (Field13)                       
-- Field14,						-- REDUCED HOURS   (Field14) 
-- Field15,                       -- WORK RELATED INDICATOR   (Field15)   
-- Field20						-- Leave Change Count (Field20)	                                                                  
               
-- )  





--SELECT DISTINCT
--  @intJobID														-- mapJobID                                   
-- ,@intJobRunLogID												-- mapJobRunLogID                           
-- ,0																-- mapDirectionFlag                                             
-- ,3																-- mapSystemID                                                                                 
-- ,@intClientID													-- mapClientID
-- ,'D'															-- mapRecordType                                                                  
-- ,'RTW'															-- mapActionCode 
-- ,'88'															-- mapErrorCode  
-- ,'RTWA' + D.KeyField1											-- KeyField1                                       
-- ,D.KeyField2													-- KeyField2                              
-- ,@intJobRunLogID												-- KeyField3
-- ,CAST(LEFT(A.Field6,1) as int) + 1                             -- Field22 
-- ,'A'															-- ADD/CORRECT					(Field1)                                                                  
-- ,D.Field2														-- EMPLOYEE ID					(Field2)  
-- ,D.Field3														-- EMPLOYEE LAST				(Field3)
-- ,D.Field4														-- EMPLOYEE FIRST				(Field4)
-- ,D.Field5														-- WORK STATE					(Field5)
-- ,LEFT(D.Field6,charIndex('-',D.Field6)-1) + '-' +  cast((LEFT(D.Field6,1) + 1) as varchar)  	-- LEAVE_ID 'CLAIMID'			(Field6)    
-- ,D.Field7
-- ,D.Field8
-- ,D.Field9
-- ,D.Field10 
-- ,D.Field11 
-- ,Convert(VarChar(10),Cast(EV.RTWDate AS DATETIME),101)
-- ,D.Field13
-- ,D.Field14
-- ,D.Field15
-- ,D.Field21

--From DataIOGenericFMLA D
--	Inner Join ArchiveDataIOGenericFMLA A
--		On A.mapJobId = D.mapJobId
--		And D.mapRecordType = A.mapRecordType
--		And A.KeyField1 = ISNULL(D.Field21,D.KeyField1)
--		And A.KeyField2 = D.KeyField2
--		And A.KeyField3 = D.KeyField3
--	Inner join DataIOFMLEvent EV
--		ON D.mapJobID = EV.mapJobID
--		AND LEFT(D.Field6,charIndex('-',D.Field6)-1) = EV.EventID



--Where
--	D.mapJobID = @intJobID
--	And D.mapRecordType = 'D'
--	And D.mapDirectionFlag = 0
--	And D.mapErrorCode Is Null
--	And D.mapActionCode = 'C'
--	And Ev.RTWDate is not null
--	AND Exists
--		(select * from ArchiveDataIOGenericFMLAHistory ARC where ARC.mapJobID = @intJobID and ARC.mapActionCode = 'RTW' And LEFT(D.Field6,charIndex('-',D.Field6)-1) = LEFT(ARC.Field6,charIndex('-',ARC.Field6)-1)  
--		and CAST(D.Field10 as date) > CAST(ARC.Field12 as date))



--Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                               
--Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg     

--/******************************************************************
--Notes  Create a combined STD row when 2 std records appear on same file for different periods
--*******************************************************************/  
Set @varLogMsg = 'Create a combined STD row when 2 std records appear on same file for different periods'   
                                                   

Select distinct                       
 null as mapErrorCode,
 D1.KeyField1,                                                                                                
 D1.KeyField2,         
 D1.KeyField3,						                                                   
 D1.Field1,							-- ADD/CORRECT  (Field1)                      
 D1.Field2,							-- EMPLOYEE ID   (Field2)
 D1.Field6,							-- LeaveID   (Field2)                   
 D1.Field9,							-- FIRST DAY OF LEAVE   (Field9)                                                                                                
 D1.Field10							-- LESTIMATED LAST DATE OF LEAVE (Field10)                                          
           
 ,Null as earliestBeginDate
 ,Null as LatestEndDate
                                         
Into #TmpSTDDates                             
         
From DataIOGenericFMLA D1
	Inner Join DataIOGenericFMLA D2
	On D2.mapJobId = D1.mapJobId
	And D1.mapRecordType = D2.mapRecordType
	And LEFT(D1.KeyField1,charIndex('-',D1.KeyField1)-1) = LEFT(D2.KeyField1,charIndex('-',D2.KeyField1)-1) 
	And D2.KeyField2 = D1.KeyField2
	And D2.KeyField3 = D1.KeyField3

Where
	D1.mapJobID = @intJobID
	And D1.mapJobRunLogID = D2.mapJobRunLogID 
	And D1.mapRecordType = 'D'
	And D2.mapRecordType = 'D'
	And D1.mapDirectionFlag = 0
	And D1.mapErrorCode Is Null
	And D2.mapErrorCode Is Null
	And D1.mapActionCode = 'N'
	And D2.mapActionCode = 'N'
	And D1.KeyField2 in ('USA-Short Term Disability')
	And D2.KeyField2 in ('USA-Short Term Disability')

	                         
Update #TmpSTDDates                                                    
Set earliestBeginDate = 1       
From #TmpSTDDates T                          
Where T.Field9 = (Select Min (CAST(T2.Field9 as date)) From #TmpSTDDates T2                                         
Where LEFT(T2.KeyField1,charIndex('-',T2.KeyField1)-1) = LEFT(T.KeyField1,charIndex('-',T.KeyField1)-1))                                        
                   

Update #TmpSTDDates                                                    
Set LatestEndDate = 1       
From #TmpSTDDates T                          
Where T.Field10 = (Select Max (CAST(T2.Field10 as date)) From #TmpSTDDates T2                                         
Where LEFT(T2.KeyField1,charIndex('-',T2.KeyField1)-1) = LEFT(T.KeyField1,charIndex('-',T.KeyField1)-1))                                        

Update #TmpSTDDates     
Set mapErrorCode = '9'    
From #TmpSTDDates T     
Where T.earliestBeginDate = 1
And T.LatestEndDate = 1


UPDATE D1
SET Field9 = EBD.Field9, Field10 = LED.Field10, Field30 = '888'
From DataIOGenericFMLA D1
	Inner Join #TmpSTDDates EBD
	--ON LEFT(D1.KeyField1,charIndex('-',D1.KeyField1)-1) = LEFT(EBD.KeyField1,charIndex('-',EBD.KeyField1)-1)
	 ON D1.KeyField1 = EBD.KeyField1
	 and EBD.mapErrorCode is null
	 And EBD.earliestBeginDate = 1
	Inner Join #TmpSTDDates LED
	 ON LEFT(D1.KeyField1,charIndex('-',D1.KeyField1)-1) = LEFT(LED.KeyField1,charIndex('-',LED.KeyField1)-1)
	 and LED.mapErrorCode is null
	 And LED.LatestEndDate = 1


Where
	D1.mapJobID = @intJobID
	And D1.mapRecordType = 'D'
	And D1.mapDirectionFlag = 0
	And D1.mapErrorCode Is Null
	And D1.mapActionCode = 'N'
	And D1.KeyField2 in ('USA-Short Term Disability')                                          

							               
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))          
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg     


--/******************************************************************          
--Notes  Error out STD records that are replaced by combination 
--*******************************************************************/         
Set @varLogMsg = 'Error out STD records that are replaced by combination'  

	Update D1                        
     Set D1.mapErrorCode = '988'                                                                                                                                                 
		From DataIOGenericFMLA D1
		inner join DataIOGenericFMLA D2
			on D1.mapjobID = D2.MapJobID
			And D1.Field2 = D2.Field2
			And D1.KeyField2 = D2.KeyField2
			And D2.Field30 = '888'

	Where
		D1.mapJobID = @intjobID
		And D1.mapRecordType = 'D'
		And D1.mapDirectionFlag = 0
		And D1.Field30 is null
		And D1.mapActionCode = 'N'
		And D1.KeyField2 in ('USA-Short Term Disability')

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                                                                                               
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

--/******************************************************************
--Notes  Create a combined STD row when 2 std records appear on same file for different periods
--*******************************************************************/    
             
Set @varLogMsg = 'Create a combined STD row when 2 std records appear on same file for different periods'   

Select distinct                       
 null as mapErrorCode,
 D1.KeyField1,                                                                                                
 D1.KeyField2,         
 D1.KeyField3,						                                                   
 D1.Field1,							-- ADD/CORRECT  (Field1)                      
 D1.Field2,							-- EMPLOYEE ID   (Field2)
 D1.Field6,							-- LeaveID   (Field2)                                                                                                
 D1.Field9,							-- FIRST DAY OF LEAVE   (Field9)                                                                                                
 D1.Field10,							-- LESTIMATED LAST DATE OF LEAVE (Field10)                                          
 Null as earliestBeginDate,
 Null as LatestEndDate

into #tmpNewCombined                         
                
From DataIOGenericFMLA D1
	Inner Join DataIOGenericFMLA D2
	On D2.mapJobId = D1.mapJobId
	And D1.mapRecordType = D2.mapRecordType
	And LEFT(D1.KeyField1,charIndex('-',D1.KeyField1)-1) = LEFT(D2.KeyField1,charIndex('-',D2.KeyField1)-1) 
	And D2.KeyField2 = D1.KeyField2
	And D2.KeyField3 = D1.KeyField3

Where
	D1.mapJobID = @intJobID
	And D1.mapJobRunLogID = D2.mapJobRunLogID 
	And D1.mapRecordType = 'D'
	And D2.mapRecordType = 'D'
	And D1.mapDirectionFlag = 0
	And D1.mapErrorCode Is Null
	And D2.mapErrorCode Is Null
	And D1.mapActionCode = 'N'
	And D2.mapActionCode = 'N'
	And D1.KeyField2 = D2.KeyField2
	And D1.mapJobRunLogID = @intJobRunLogID

Update #tmpNewCombined                                     
Set earliestBeginDate = 1 
From #tmpNewCombined T                          
Where T.Field9 = (Select Min (CAST(T2.Field9 as date)) From #tmpNewCombined T2                                         
Where LEFT(T2.KeyField1,charIndex('-',T2.KeyField1)-1) = LEFT(T.KeyField1,charIndex('-',T.KeyField1)-1))                                        
                   

Update #tmpNewCombined                               
Set LatestEndDate = 1       
From #tmpNewCombined T                         
Where T.Field10 = (Select Max(CAST(T2.Field10 as date)) From #tmpNewCombined T2                                         
Where LEFT(T2.KeyField1,charIndex('-',T2.KeyField1)-1) = LEFT(T.KeyField1,charIndex('-',T.KeyField1)-1)) 

Update #tmpNewCombined                                                    
Set mapErrorCode = '7'    
From #tmpNewCombined T     
Where T.earliestBeginDate = 1
And T.LatestEndDate = 1

select *
from #tmpNewCombined

UPDATE D1
SET Field9 = EBD.Field9, Field10 = LED.Field10, Field30 = '777'
From DataIOGenericFMLA D1
	Inner Join #tmpNewCombined EBD
	 ON D1.KeyField1 = EBD.KeyField1
	 and D1.KeyField2 = EBD.KeyField2
	 and EBD.mapErrorCode is null
	 And EBD.earliestBeginDate = 1
	Inner Join #tmpNewCombined LED
	 ON LEFT(D1.KeyField1,charIndex('-',D1.KeyField1)-1) = LEFT(LED.KeyField1,charIndex('-',LED.KeyField1)-1)
	 And D1.KeyField2 = LED.KeyField2
	 and LED.mapErrorCode is null
	 And LED.LatestEndDate = 1

Where
	D1.mapJobID = @intJobID
	And D1.mapRecordType = 'D'
	And D1.mapDirectionFlag = 0
	And D1.mapErrorCode Is Null
	And D1.mapActionCode = 'N'


Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                                                                                               
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

--/******************************************************************          
--Notes  Error out records that are replaced by combination 
--*******************************************************************/         
	Set @varLogMsg = 'Error out records that are replaced by combination'  

	Update D1                        
Set D1.mapErrorCode = '977'                                                                                                                                                 
		From DataIOGenericFMLA D1
		inner join DataIOGenericFMLA D2
			on D1.mapjobID = D2.MapJobID
			And D1.Field2 = D2.Field2
			And D1.KeyField2 = D2.KeyField2
			And D2.Field30 = '777'

	Where
		D1.mapJobID = @intjobID
		And D1.mapRecordType = 'D'
		And D1.mapDirectionFlag = 0
		And D1.Field30 is null
		And D1.mapActionCode = 'N'
	

Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount) 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


--/******************************************************************
--Create an Add row for Intermittent Paid Leaves closed without a Confirmed RTW Date Coded - Added 08/08
--*******************************************************************/                 
Set @varLogMsg = 'Update a Change row for Intermittent Paid Leaves closed without a Confirmed RTW Date Coded - Generated in Job Logic'   
                                                   
                                                         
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
 Field3,						-- EMPLOYEE LAST (Field3) 
 Field4,						-- EMPLOYEE FIRST   (Field4)
 Field5,						-- WORK STATE   (Field5)  
 Field6,							-- LEAVE_ID     (Field6)                                                                                                
 Field7,                        -- LEAVE_TYPE  (Field7)         
 Field8,						-- LEAVE OF ABSENCE TYPE  (Field8)                                         
 Field9,                        -- FIRST DAY OF LEAVE   (Field9)                                                                                                
 Field10,                       -- LESTIMATED LAST DATE OF LEAVE (Field10)                                                                                                
 Field11,						-- LAST DAY WORKED   (Field11)                                                            
 Field12,						-- CONFIRMED RTW DATE    (Field12)                                          
 Field13,						-- STATUS     (Field13)                       
 Field14,						-- REDUCED HOURS   (Field14) 
 Field15,                       -- WORK RELATED INDICATOR   (Field15)   
 Field20						-- Leave Change Count (Field20)	                                                                  
               
 )                         
SELECT DISTINCT
	@intJobID														-- mapJobID                                   
	,@intJobRunLogID												-- mapJobRunLogID             
	,0																-- mapDirectionFlag             
	,3																-- mapSystemID                                                                                 
	,@intClientID													-- mapClientID
	,'D'															-- mapRecordType                                                                  
	,'RC'															-- mapActionCode 
	,'88'															-- mapErrorCode  
	,D.KeyField1													-- KeyField1                                       
	,D.KeyField2												    -- KeyField2                              
	,'RC'+ D.KeyField3											    -- KeyField3
	,D.Field1														-- ADD/CORRECT					(Field1)                                                                  
	,D.Field2														-- EMPLOYEE ID					(Field2)  
	,D.Field3														-- EMPLOYEE LAST				(Field3)
	,D.Field4														-- EMPLOYEE FIRST				(Field4)
	,D.Field5														-- WORK STATE					(Field5)
	,D.Field6														-- LEAVE_ID 'CLAIMID'			(Field6)    
	,D.Field7
	,D.Field8
	,D.Field9
	,D.Field10 
	,D.Field11 
	,D.Field12
	,D.Field13
	,D.Field14
	,D.Field15
	,D.Field21

	From DataIOGenericFMLA D
	Where
		D.mapJobID = @intJobID
		And D.mapRecordType = 'D'
		And D.mapDirectionFlag = 0
		And (D.mapErrorCode Is Null or D.mapErrorCode = '88')
		And D.mapActionCode = 'C'
		And D.KeyField2 = 'USA-Intermittent Parental Leave'
		And D.Field12 is not null

Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount) 
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
/*************************************************************************                                      
Update MapErrorCode for 'C' records with no dates reported
*************************************************************************/                                                                                      
   Set  @varLogMsg = 'Error Out C records with no dates reported'                                                 
                                                             
	UPDATE D
	SET MapErrorCode = '95'
	FROM DataIOGenericFMLA D
	WHERE D.mapJobID = @intJobID
		And D.mapActionCode IN ('RC','T','N')
		And (D.mapErrorCode is null or D.mapErrorCode = '88')
		And isNull(D.Field9,'') = ''
		And isNull(D.Field10,'') = ''
		And isNull(D.Field11,'') = ''
		And isNull(D.Field12,'') = ''
				

	Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount) 
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/*************************************************************************                              
Error out All Pending Records. March 08, 2018. Rev 22
*************************************************************************/                                                                                       
   Set  @varLogMsg = 'Error Out All Pending Records'                                                                                      
                                                             
	UPDATE D
	SET MapErrorCode = '80'
	FROM DataIOGenericFMLA D
	WHERE D.mapJobID = @intJobID
		And D.mapClientID = @intClientID
		And D.mapRecordType = 'D'
		And D.mapDirectionFlag = 0
		And D.KeyField2 = 'USA-Pending Leave'
				

	Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)                                   
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


/************************************************************************************************          
Notes  Error out earliest RTW record when 2 periods are approved and closed on same day 
*************************************************************************************************/         
Set @varLogMsg = 'Error out earliest RTW record when 2 periods are approved and closed on same day'  

	Update D1                        
     Set D1.mapErrorCode = '70'                                                                                                                                                 
		From DataIOGenericFMLA D1
		inner join DataIOGenericFMLA D2
			on D1.mapjobID = D2.MapJobID
			And D1.Field2 = D2.Field2
			And D1.Field6 = D2.Field6
			And D1.Field11 = D2.Field11
			And D1.Field12 = D2.Field12

		Where
			D1.mapJobID = @intJobID
			And D1.mapRecordType = 'D'
			And D1.mapDirectionFlag = 0
			And D1.field12 is not null
			And D2.field12 is not null
			And D1.mapActionCode = 'N'
			And D1.mapActionCode = 'N'
			and D1.mapErrorCode is null
			and D2.mapErrorCode is null
			And D2.Field9 != D1.Field9
			And D2.Field10 != D1.Field10
			AND cast(D1.Field9 as date) < cast(D2.Field9 as date)

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                                                                                               
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/************************************************************************************************          
Notes  Error out a change record (RC+ KF1) when a reopen exists (RO+KF1) 
*************************************************************************************************/         
Set @varLogMsg = ' Error out a change record (RC+ KF1) when a reopen exists (RO+KF1) on the same jobRunLogID'  

	Update D1                        
     Set D1.mapErrorCode = '71'                                                                                                                                                 
		From DataIOGenericFMLA D1
		inner join DataIOGenericFMLA D2
			on D1.mapjobID = D2.MapJobID
			And D1.KeyField2 = D2.KeyField2
			And D1.KeyField3 = D2.KeyField3
			And D1.Field2 = D2.Field2
			And D1.Field6 = D2.Field6


		Where
			D1.mapJobID = @intJobID
			And D1.mapRecordType = 'D'
			And D1.mapDirectionFlag = 0
			And D1.mapActionCode = D2.mapActionCode
			And D1.KeyField1 like 'RC%'
			And D2.KeyField1 like 'RO%'
			And D1.MapErrorCode in ('88')


Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                                                                                               
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


/*************************************************************************                                      
Update MapErrorCode for records with '12/31/3000' dates reported
*************************************************************************/                                           
   Set  @varLogMsg = 'Error Out C records with no dates reported'        
                                                             
	UPDATE D
	SET MapErrorCode = '72'
	FROM DataIOGenericFMLA D
	WHERE D.mapJobID = @intJobID
		And D.mapActionCode IN ('RC','T','N')
		And (D.mapErrorCode is null or D.mapErrorCode = '88')
		And isNull(D.Field10,'') = '12/31/3000'

				

	Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount) 
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/*******************************************************************************************                   
   ***** This code is used to Produce a Full Open File of all the protections/Leaves                  
   ***** that are currently open                                                                     
   *******************************************************************************************/                                                                                
                             
   Set  @varLogMsg = 'Produce a Full Open File of all the current open protections/Leaves'                                                       
                           
   Exec sp_mapGetDBRegValue @intClientID,                                                                                       
        @intJobID,                   
         'CurrentOpenLeaves',                             
  @vcRegValue OUTPUT                                                               
         
    If (ISNULL(@vcRegValue,0) = 1)                                                             
	Begin                                         
     Update D                                     
		Set mapErrorCode = '999' 
		FROM DataIOGenericFMLA D                                                                      
		 INNER JOIN  DataIOFMLEvent Ev                                       
		  ON Ev.mapJobID = D.mapJobID                                                    
		  AND CAST(EV.EventID as varchar) = SUBSTRING(CAST(D.field6 as varchar),0,CHARINDEX('-',D.field6,0))                               
		WHERE Ev.mapJobID = @intJobID                                                                      
		  AND Ev.OpenLeaveIndicatorCode = 'C'
		  AND D.mapRecordType in ('D')                  
	End  
                                         
         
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


go
dba.stagetodbo
go
