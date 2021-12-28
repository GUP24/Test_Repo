CREATE PROCEDURE [stage].[sp_JobLogic_BEST_Capital_One_CustomReport]                            
(                                
	@intClientID		as int,
	@intJobID			as int,
	@intJobRunLogID		as int,
	@intTestMode		as int,
	@intAuditMode		as int,
	@intTrackChanges	as int
)                                                         
AS  
/******************************************************************                              
Purpose : This Proc will add Change Data to DataIOGeneric_BEST for use in the Change Report                       
Returns : None       
Authors : Seamus Cunningham July 2017
History :                               
Notes   :                                
*******************************************************************/  
DECLARE @varStoredProc varchar(200)                              
DECLARE @varLogMsg     varchar(500)   
DECLARE @varSPName     varchar(200)                            
DECLARE @varMessage    varchar(200)  

BEGIN TRY                               
SET @varStoredProc = 'sp_JobLogic_BEST_Capital_One_CustomReport'  
SET @varLogMsg = 'Add Report Change Data to DataIOGeneric_BEST' 

INSERT INTO DataIOGeneric_BEST
(
	 mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,KeyField1
	,KeyField2
	,KeyField3
	,Field1
	,Field2
	,Field3
	,Field4
	,Field5
	,Field6
)
SELECT DISTINCT  
@intJobID,
@intJobRunLogID,
1,
1,
@intClientID,
'RChange',
'RChange: ' + D.KeyField1,
 D.KeyField2,
 D.KeyField3,

D.Field16 as BILL_CLIENT_ID,
D.Field1 as SSN,
D.Field2 as PolicyNumber,
D.Field4 as EEID,
 '|' +
  Case When IsNull (D.Field5,'') <> IsNull (A.Field5,'') Then 'First Name|' Else '' End
+ Case When IsNull (D.Field6,'') <> IsNull (A.Field6,'') Then 'Middle initial|' Else '' End
+ Case When IsNull (D.Field7,'') <> IsNull (A.Field7,'') Then 'Last name|' Else '' End
+ Case When IsNull (D.Field8,'') <> IsNull (A.Field8,'') Then 'Address line 1|' Else '' End
+ Case When IsNull (D.Field9,'') <> IsNull (A.Field9,'') Then 'Address line 2|' Else '' End
+ Case When IsNull (D.Field10,'') <> IsNull (A.Field10,'') Then 'City|' Else '' End
+ Case When IsNull (D.Field11,'') <> IsNull (A.Field11,'') Then 'State|' Else '' End
+ Case When IsNull (D.Field12,'') <> IsNull (A.Field12,'') Then 'Zip|' Else '' End
+ Case When IsNull (D.Field13,'') <> IsNull (A.Field13,'') Then 'Pay Frequency|' Else '' End
+ Case When IsNull (D.Field14,'') <> IsNull (A.Field14,'') Then 'Employee status|' Else '' End
+ Case When IsNull (D.Field15,'') <> IsNull (A.Field15,'') Then 'Emp Status Eff Date|' Else '' End
AS  CHANGED_FIELD,
'|' + 
  Case When IsNull (D.Field5,'') <> IsNull (A.Field5,'') Then IsNull(D.Field5,'') + '|' Else '' End
+ Case When IsNull (D.Field6,'') <> IsNull (A.Field6,'') Then IsNull(D.Field6,'') + '|' Else '' End
+ Case When IsNull (D.Field7,'') <> IsNull (A.Field7,'') Then IsNull(D.Field7,'') + '|' Else '' End
+ Case When IsNull (D.Field8,'') <> IsNull (A.Field8,'') Then IsNull(D.Field8,'') + '|' Else '' End
+ Case When IsNull (D.Field9,'') <> IsNull (A.Field9,'') Then IsNull(D.Field9,'') + '|' Else '' End
+ Case When IsNull (D.Field10,'') <> IsNull (A.Field10,'') Then IsNull(D.Field10,'') + '|' Else '' End
+ Case When IsNull (D.Field11,'') <> IsNull (A.Field11,'') Then IsNull(D.Field11,'') + '|' Else '' End
+ Case When IsNull (D.Field12,'') <> IsNull (A.Field12,'') Then IsNull(D.Field12,'') + '|' Else '' End
+ Case When IsNull (D.Field13,'') <> IsNull (A.Field13,'') Then IsNull(D.Field13,'') + '|' Else '' End
+ Case When IsNull (D.Field14,'') <> IsNull (A.Field14,'') Then IsNull(D.Field14,'') + '|' Else '' End
+ Case When IsNull (D.Field15,'') <> IsNull (A.Field15,'') Then IsNull(D.Field15,'') + '|' Else '' End
AS CURRENT_DATA
 
From DataIOGeneric_BEST D
	Inner Join ArchiveDataIOGeneric_BEST A
	On           A.mapJobId = D.mapJobId
	And          D.mapRecordType = A.mapRecordType
	And          A.KeyField1 = D.KeyField1
	And          A.KeyField2 = D.KeyField2
	And          A.KeyField3 = D.KeyField3

Where
	D.mapJobID = @intJobID
	And D.mapRecordType = 'D'
	And D.mapDirectionFlag = 0
	And D.mapErrorCode Is Null
	And D.mapActionCode = 'C'
	And ((IsNull (D.Field2,'') <> IsNull (A.Field2,''))
	or   (IsNull (D.Field3,'') <> IsNull (A.Field3,''))
	or   (IsNull (D.Field4,'') <> IsNull (A.Field4,''))
	or   (IsNull (D.Field5,'') <> IsNull (A.Field5,''))
	or   (IsNull (D.Field6,'') <> IsNull (A.Field6,''))
	or   (IsNull (D.Field7,'') <> IsNull (A.Field7,''))
	or   (IsNull (D.Field8,'') <> IsNull (A.Field8,''))
	or   (IsNull (D.Field9,'') <> IsNull (A.Field9,''))
	or   (IsNull (D.Field10,'') <> IsNull (A.Field10,''))
	or   (IsNull (D.Field11,'') <> IsNull (A.Field11,''))
	or   (IsNull (D.Field12,'') <> IsNull (A.Field12,''))
	or   (IsNull (D.Field13,'') <> IsNull (A.Field13,''))
	or   (IsNull (D.Field15,'') <> IsNull (A.Field15,'')))
Order by BILL_CLIENT_ID, SSN

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg     

END TRY

BEGIN CATCH                           
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)
                            
   -- Store the Error Message in the var                            
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                            
                               
   --This will Raise the Error with the SP Name :: Error Message Set Above                            
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                            
                               
   /*************************************************************************                            
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                            
   *************************************************************************/                            
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                            
                               
   RAISERROR(@varMessage, 16, 1)                            
                            
END CATCH; 


go
dba.stagetodbo
go
