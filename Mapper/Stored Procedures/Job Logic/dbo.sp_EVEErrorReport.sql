Create Procedure [Stage].[sp_EVEErrorReport]
      (
       @intClientID    as int,
       @intJobID      as int,
       @intSystemID  as int,
       @intJobRunLogID  as int,
       @intTestMode    as int,
       @intAuditMode    as int,
       @intTrackChanges as int
      )

As Begin

/******************************************************************
Purpose : This Proc will run job-specific logic for EVE Error Report

Inputs  : ClientID, JobID, TestMode, AuditMode, TrackChanges

Returns : None

Authors : Larry Huse 4/2/2021 - TASK0523190

Notes:    
*******************************************************************/

Declare @intError int
Declare @varMessage varchar(255)
Declare @varSPName varchar(50)
Declare @varStoredProc varchar(200)
Declare @varLogMsg  varchar(500)
Declare @varDWGroupID varchar(20)
Declare @key   varchar(30)
Declare @DetailRecords int
Declare @vcRegValue   varchar(255)

DECLARE @runDate DATETIME
DECLARE @BeginDate DATETIME
DECLARE @EndDate DATETIME
declare @PreEditJobID int

 /*
  Declare @intClientID  int
  Declare @intJobID   int
  Declare @intJobRunLogID  int
  Declare @intTestMode  int
  Declare @intAuditMode  int
  Declare @intTrackChanges int
  Declare  @intSystemID   int
  Set  @intClientID  = 20033
  Set  @intJobID    = 4411
  Set  @intSystemID    = 1
  Set  @intJobRunLogID  = -1
  Set  @intTestMode   = 1
  Set  @intAuditMode  = 0
  Set  @intTrackChanges = 0
 */

Set @varStoredProc = object_name(@@PROCID)    


/******************************************************************
   Get JobRunLogID
 *******************************************************************/
Set  @varLogMsg = 'Get JobRunLogID'

Exec sp_mapGetDBRegValue
@intClientID,
@intJobID,
'CurrentJobRunLogID',
@vcRegValue OUTPUT

Set  @intJobRunLogID = @vcRegValue

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
   Get PreEditJobID
 *******************************************************************/
Set  @varLogMsg = 'Get PreEditJobID'

Exec sp_mapGetDBRegValue
@intClientID,
@intJobID,
'PreEditJobID',
@vcRegValue OUTPUT

Set  @PreEditJobID = @vcRegValue

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


/******************************************************************
  Set Run Date
*******************************************************************/
SET @varLogMsg = 'Set Run Date'

EXEC sp_mapGetDBRegValue
@intClientID,
@intJobID,
'JobRunDate',
@vcRegValue OUTPUT

IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)
BEGIN
      SET @runDate = GetDate()
END
ELSE
BEGIN
      SET @runDate = CONVERT(datetime, @vcRegValue)
END

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


select @BeginDate = DATEADD(mm,DATEDIFF(mm,0,DATEADD(mm,-1,@runDate)), 0)
select @EndDate = DATEADD(ms,-1,DATEADD(mm,DATEDIFF(mm,0,@runDate),0))

/******************************************************************                        
 Detail Mapping - Detail                        
*******************************************************************/                        
Set @varLogMsg = 'Detail Mapping - Detail'                        
                
Insert Into DataIOGeneric (                        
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
 KeyField3
,Field1
,Field2
,Field3
,Field4
,Field5
,Field6
,Field7
,Field8
,Field9
,Field10
,Field11)
      

Select @intJobID,              -- mapJobID                      
	@intJobRunLogID,            -- mapJobRunLogID          
	0,                -- mapDirectionFlag                      
	@intSystemID,             -- mapSystemID                      
	@intClientID,             -- mapClientID                                 
	'DTL',               -- mapRecordType                                   
	NULL,               -- mapActionCode                      
	NULL,               -- mapErrorCode                
	h.errorLogID,     -- KeyField1   
	h.errorLogID,		-- keyfield2               
	h.errorLogID,
	c.CustomerNumber, 
	c.CustomerName, 
	c.FileCreator, 
	h.mapRecordType, 
	h.EmployeeID, 
	dbo.fnReplaceAll(dbo.fnReplaceAll(dbo.fnReplaceAll(dbo.fnReplaceAll(dbo.fnReplaceAll(dbo.fnReplaceAll(dbo.fnReplaceAll(dbo.fnReplaceAll(dbo.fnReplaceAll(dbo.fnReplaceAll(h.ErrorDescription, '%[0-9][0-9]/[0-9][0-9]/[0-9][0-9][0-9][0-9]%', 10, ''),'%[0-9][0-9][0-9][0-9][-][0-9][0-9][-][0-9][0-9][T][0-9][0-9][:][0-9][0-9][:][0-9][0-9]%', 19, ''),'%[0-9][0-9][0-9][0-9][-][0-9][0-9][-][0-9][0-9][ ][0-9][0-9][:][0-9][0-9][:][0-9][0-9][.][0-9][0-9][0-9][0-9][0-9][0-9]%', 26, ''),'%[(][.][0-9][0-9][0-9][)]%', 6, ''),'%[(][0-9][)]%',3,''),'%[(][0-9][0-9][)]%',4,''),'%[(][0-9][0-9][0-9][)]%',5,''),'%[(][0-9][0-9][0-9][0-9][)]%',6,''),'%[(][0-9][0-9][0-9][0-9][0-9][)]%',7,''),'%[(][0-9][0-9][0-9][0-9][0-9][0-9][)]%',8,''), 
	case
		when h.uniquevalue like '%/%' then
			substring(h.uniquevalue, charindex('/',h.uniquevalue) + 1,len(h.uniquevalue) - (charindex('/',h.uniquevalue) + 1)+1)
		else
			null
	end as Product,
	h.Severity, 
	convert(varchar(10),h.PreEditRunDate,101),
	h.FieldName,
	a.TCSVersionNumber
from maptcserrorhistoricallog h
	inner join mapTCSCustomerConfig c
		on h.TCSCustomerNumber = c.CustomerNumber
	left join mapTCSAuditLog a
		on h.mapauditlogid = a.mapauditlogid
where h.PreEditRunDate >= @BeginDate and PreEditRunDate <= @EndDate 
	and h.mapJobID = @PreEditJobID

	  

Return

ErrorHandler:
 --Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



 -- Store the Error Message in the var
 Select @varMessage = Case @intError
       When 1 Then 'Error: There was a problem with ' + @varLogMsg + '.'
       Else 'General Error at ' + Cast(@intError as varchar)
      End

 --This will Raise the Error with the SP Name :: Error Message Set Above
 Set @varMessage = @varSPName + ' :: ' + IsNull(@varMessage,'')

 /*************************************************************************
 Log Error and Conclude Job Logging to mapDataProcessorMonitor
 *************************************************************************/
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0


 RaisError (@varMessage, 16, 1)

 Return
End

go
dba.stagetodbo
go
