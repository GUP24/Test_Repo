CREATE PROCEDURE [stage].[sp_JobLogic_BEST_Quest_Corestream_CustomReport]                            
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
SET @varStoredProc = 'sp_JobLogic_BEST_Quest_Corestream_CustomReport'  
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

D.Field28 as BILL_CLIENT_ID,
D.Field1 as SSN,
D.Field2 as PolicyNumber,
D.Field3 as EEID,
 '|' +
  Case When IsNull (D.Field2,'') <> IsNull (A.Field2,'') Then 'Employee ID|' Else '' End
+ Case When IsNull (D.Field3,'') <> IsNull (A.Field3,'') Then 'First Name|' Else '' End
+ Case When IsNull (D.Field4,'') <> IsNull (A.Field4,'') Then 'Middle Name|' Else '' End
+ Case When IsNull (D.Field5,'') <> IsNull (A.Field5,'') Then 'Last Name|' Else '' End
+ Case When IsNull (D.Field6,'') <> IsNull (A.Field6,'') Then 'SSN|' Else '' End
+ Case When IsNull (D.Field9,'') <> IsNull (A.Field9,'') Then 'Birth Date|' Else '' End
+ Case When IsNull (D.Field10,'') <> IsNull (A.Field10,'') Then 'Deductions Per Year|' Else '' End
+ Case When IsNull (D.Field11,'') <> IsNull (A.Field11,'') Then 'Payroll Group Code|' Else '' End
+ Case When IsNull (D.Field12,'') <> IsNull (A.Field12,'') Then 'Employment Status Code|' Else '' End
+ Case When IsNull (D.Field13,'') <> IsNull (A.Field13,'') Then 'Employment Status Effective Date|' Else '' End
+ Case When IsNull (D.Field15,'') <> IsNull (A.Field15,'') Then 'Home Address Line 1|' Else '' End
+ Case When IsNull (D.Field18,'') <> IsNull (A.Field18,'') Then 'Home City|' Else '' End
+ Case When IsNull (D.Field19,'') <> IsNull (A.Field19,'') Then 'Home Region Code|' Else '' End
+ Case When IsNull (D.Field20,'') <> IsNull (A.Field20,'') Then 'Home Postal Code|' Else '' End
+ Case When IsNull (D.Field25,'') <> IsNull (A.Field25,'') Then 'Employee Type|' Else '' End
AS  CHANGED_FIELD,
'|' + 
  Case When IsNull (D.Field2,'') <> IsNull (A.Field2,'') Then D.Field2 + '|' Else '' End
+ Case When IsNull (D.Field3,'') <> IsNull (A.Field3,'') Then D.Field3 + '|' Else '' End
+ Case When IsNull (D.Field4,'') <> IsNull (A.Field4,'') Then D.Field4 + '|' Else '' End
+ Case When IsNull (D.Field5,'') <> IsNull (A.Field5,'') Then D.Field5 + '|' Else '' End
+ Case When IsNull (D.Field6,'') <> IsNull (A.Field6,'') Then D.Field6 + '|' Else '' End
+ Case When IsNull (D.Field9,'') <> IsNull (A.Field9,'') Then D.Field9 + '|' Else '' End
+ Case When IsNull (D.Field10,'') <> IsNull (A.Field10,'') Then D.Field10 + '|' Else '' End
+ Case When IsNull (D.Field11,'') <> IsNull (A.Field11,'') Then D.Field11 + '|' Else '' End
+ Case When IsNull (D.Field12,'') <> IsNull (A.Field12,'') Then D.Field12 + '|' Else '' End
+ Case When IsNull (D.Field13,'') <> IsNull (A.Field13,'') Then D.Field13 + '|' Else '' End
+ Case When IsNull (D.Field15,'') <> IsNull (A.Field15,'') Then D.Field15 + '|' Else '' End
+ Case When IsNull (D.Field18,'') <> IsNull (A.Field18,'') Then D.Field18 + '|' Else '' End
+ Case When IsNull (D.Field19,'') <> IsNull (A.Field19,'') Then D.Field19 + '|' Else '' End
+ Case When IsNull (D.Field20,'') <> IsNull (A.Field20,'') Then D.Field20 + '|' Else '' End
+ Case When IsNull (D.Field25,'') <> IsNull (A.Field25,'') Then D.Field25 + '|' Else '' End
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
	or   (IsNull (D.Field9,'') <> IsNull (A.Field9,''))
	or   (IsNull (D.Field10,'') <> IsNull (A.Field10,''))
	or   (IsNull (D.Field11,'') <> IsNull (A.Field11,''))
	or   (IsNull (D.Field12,'') <> IsNull (A.Field12,''))
	or   (IsNull (D.Field13,'') <> IsNull (A.Field13,''))
	or   (IsNull (D.Field15,'') <> IsNull (A.Field15,''))
	or   (IsNull (D.Field18,'') <> IsNull (A.Field18,''))
	or   (IsNull (D.Field19,'') <> IsNull (A.Field19,''))
	or   (IsNull (D.Field20,'') <> IsNull (A.Field20,''))
	or   (IsNull (D.Field25,'') <> IsNull (A.Field25,'')))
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
