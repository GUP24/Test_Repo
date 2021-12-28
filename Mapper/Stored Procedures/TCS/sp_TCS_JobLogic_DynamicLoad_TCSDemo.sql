CREATE PROCEDURE [STAGE].[sp_TCS_JobLogic_DynamicLoad_TCSDemo]                    
(                      
 @intClientID		as int,                       
 @intJobID			as int,                      
 @intJobRunLogID    as int, 
 @intSystemID		as int,                    
 @intPrintOnly		as int                 
)    
                    
AS 

/******************************************************************                    
Purpose : This Proc will run job-specific logic for Seven Eleven                   
                    
Inputs  : EmployersID                    
   JobID                    
   LoadLogID                    
   TestMode                    
                     
Returns :   None                    
                  
Authors : Seamus Cunninghm QC98938  09/17/2010                                        
History:  
Notes:                                          
Sample:                    
                    
-- Declare @intClientID		int		=	99999
-- Declare @intJobID		int		=	5394
-- Declare @intJobRunLogID	int		=	100001                
-- Declare @intSystemID		int		=	1
-- Declare @intPrintOnly	int		=	1                 
                    
EXEC [dbo].[sp_TCS_JobLogic_DynamicLoad_TCSDemo] @intClientID, @intJobID, @intJobRunLogID, @intSystemID, @intPrintOnly                 
*******************************************************************/

/******************************************************************
Setup Variables 
*******************************************************************/
DECLARE @varStoredProc  varchar(200)  
DECLARE @varLogMsg   varchar(200)    

SET @varStoredProc = OBJECT_NAME(@@PROCID)      

/******************************************************************
Get TCS CustomerNumber from Job Reg or mapEmployers/SourceExternalID
*******************************************************************/

DECLARE @varCustomerNumber varchar(255)  

EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'TCS_CustomerNumber',@varCustomerNumber OUTPUT       
Set @varCustomerNumber = isnull(@varCustomerNumber,(Select E.SourceExternalID From mapEmployers E join mapJobs J on J.mapEmployersID = E.mapEmployersID and J.mapJobsID = @intJobID))

if @varCustomerNumber is Null 
	Begin
		Set @varLogMsg = @varStoredProc + ' :: ' + 'TCS_CustomerNumber is Null! Please use Job Registry or mapEmployers-SourceExternalID to set this value!'
		GOTO ERRORHANDLER
	End 

SET @varLogMsg = 'TCS_CustomerNumber: ' + @varCustomerNumber    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR  

/******************************************************************
Get the First Row of the File (Headings)
*******************************************************************/
Declare @FirstRow as int = (Select Min(mapRecordID)  from DataIOGeneric where mapJobID = @intJobID)

/******************************************************************
Setup File Headings / Table Mappings 
These need to match the actual headings on the file to the actual Field names in the load table 
=========================================
Note: this can be added to a config table 
=========================================
******************************************************************/

DECLARE @TableMappingCount as int 
DECLARE @TableMapping TABLE (FieldName Varchar(200), FileFieldHeading Varchar(200), DateFormatNum Varchar(5),  Processed int )
DECLARE @TCSDemo_ConfigID as varchar(255) 
 
EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'TCSDemo_TableMapping_ConfigID', @TCSDemo_ConfigID OUTPUT  

Insert into @TableMapping (FieldName, FileFieldHeading, DateFormatNum, Processed)
Select Field1, Field2, Field3, 0 
From mapJobDataConfig where mapJobDataConfigDetailID = cast(@TCSDemo_ConfigID as int) and ActiveConfiguration = 1 and mapJobID = @intJobID 

Set @TableMappingCount = (Select Count(*) from @TableMapping)

SET @varLogMsg = 'Setup File Headings / Table Mappings (Number of Mappings Created: ' +  cast(@TableMappingCount as varchar) + ' )'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR  

/******************************************************************
Build Actual File Headings Mapping Table  
*******************************************************************/
DECLARE @FileMappingCount as int 
DECLARE @FileMapping TABLE (FieldNum Varchar(20), FieldHeading Varchar(200))

INSERT INTO @FileMapping(FieldNum,  FieldHeading) 
Select 'Field1',  Field1  from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union  
Select 'Field2',  Field2  from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union
Select 'Field3',  Field3  from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field4',  Field4  from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field5',  Field5  from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field6',  Field6  from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field7',  Field7  from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field8',  Field8  from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field9',  Field9  from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field10', Field10 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field11', Field11 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field12', Field12 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field13', Field13 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field14', Field14 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field15', Field15 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field16', Field16 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field17', Field17 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field18', Field18 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field19', Field19 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field20', Field20 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field21', Field21 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field22', Field22 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field23', Field23 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field24', Field24 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field25', Field25 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field26', Field26 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field27', Field27 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field28', Field28 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field29', Field29 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field30', Field30 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field31', Field31 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field32', Field32 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field33', Field33 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field34', Field34 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field35', Field35 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field36', Field36 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field37', Field37 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field38', Field38 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field39', Field39 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field40', Field40 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union
Select 'Field41', Field41 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field42', Field42 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field43', Field43 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field44', Field44 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field45', Field45 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field46', Field46 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field47', Field47 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field48', Field48 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field49', Field49 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow Union 
Select 'Field50', Field50 from DataIOGeneric where mapJobID = @intJobID and mapRecordID = @FirstRow 

--Remove Blanks 
Delete From @FileMapping where FieldHeading is null

Set @FileMappingCount = (Select Count(*) from @FileMapping)

SET @varLogMsg = 'Build File Mappings (Number of File Headings found: ' +  cast(@FileMappingCount as varchar) + ' )'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR  

if isnull(@FileMappingCount,0) = 0  
	Begin
		Set @varLogMsg = @varStoredProc + ' :: ' + 'No File Headings Matches Found! Cannot load Data to DataIOTCSDemo! Check file Headings and Mapping Config data, to see if these are valid!'
		GOTO ERRORHANDLER
	End 

if isNull(@intPrintOnly,0) = 1 
	Select * from  @FileMapping

/******************************************************************
Build Dynamic Insert to DataIOTCSDemo
*******************************************************************/
-- Part 1 : Start Insert Statment 
DECLARE @DynamicInsert as VarChar(Max) = 
	'INSERT INTO [dbo].[DataIOTCSDemo] ( [mapDataChangeDate], [mapJobID], [mapJobRunLogID], [mapDirectionFlag], [mapSystemID], [mapClientID], [mapRecordType], [RecordType], [CustomerNumber] '

DECLARE @DynamicInsertP2 as VarChar(2000) = '' 

-- Part 2 : If the FieldHeading is found it will add the insert Field to the Insert side of the statement. 
Declare @FieldName as varchar(200)
Declare @FieldNum as varchar(200)

While (Select Count(*) From @TableMapping Where Processed = 0) > 0
Begin
    Select Top 1 @FieldName = FieldName From @TableMapping Where Processed = 0
	Set @FieldNum = Null 
	
	
	
	Select @FieldNum = FieldNum From @FileMapping where FieldHeading = (
						Select FileFieldHeading From @TableMapping Where FieldName = @FieldName)
	

	Declare @DateFormat as int = (Select cast(isNull(DateFormatNum,0) as int) From @TableMapping Where FieldName = @FieldName)
	

	Set @DynamicInsert = (Select isnull((Select @DynamicInsert + ', [' + @FieldName + ']' From @FileMapping where FieldHeading =  (
						Select FileFieldHeading From @TableMapping Where FieldName = @FieldName )), @DynamicInsert))
	
	if Upper(@FieldName) = Upper('EmployeeFirstName')
		Set @FieldNum = 'UPPER(Left(' + @FieldNum + ' ,50)) '
	
	if Upper(@FieldName) = Upper('EmployeeMiddleName')
		Set @FieldNum = 'UPPER(Left(' + @FieldNum + ' ,50)) '
	
	if Upper(@FieldName) = Upper('EmployeeLastName')
		Set @FieldNum = 'UPPER(Left(' + @FieldNum + ' ,50)) '

	if Upper(@FieldName) = Upper('StreetAddress1')
		Set @FieldNum = 'Left(' + @FieldNum + ' ,50) '
	
	if Upper(@FieldName) = Upper('StreetAddress2')
		Set @FieldNum = 'Left(' + @FieldNum + ' ,50) '
	
	if Upper(@FieldName) = Upper('StreetAddress3')
		Set @FieldNum = 'Left(' + @FieldNum + ' ,50) '
	
	if Upper(@FieldName) = Upper('City')
		Set @FieldNum = 'Left(' + @FieldNum + ' ,50) '

	if Upper(@FieldName) = Upper('ResidenceStateProvince')
		Set @FieldNum = 'Left(' + @FieldNum + ' ,25) '
	
	if Upper(@FieldName) = Upper('PostalCode')
		Set @FieldNum = 'Left(' + @FieldNum + ' ,15) '

	if Upper(@FieldName) = Upper('CountryCode')
		Set @FieldNum = 'Left(' + @FieldNum + ' ,50) '
	
	if Upper(@FieldName) = Upper('WorkStateProvince')
		Set @FieldNum = 'Left(' + @FieldNum + ' ,25) '

	if Upper(@FieldName) = Upper('Gender')
		Set @FieldNum = 'Left(' + @FieldNum + ' ,1) '
			
	if Upper(@FieldName) = Upper('Occupation')
		Set @FieldNum = 'Left(' + @FieldNum + ' ,100) '
			
	if Upper(@FieldName) = Upper('EmploymentStatus')
		Set @FieldNum = 'Left(' + @FieldNum + ' ,25) '

	if Upper(@FieldName) = Upper('WeeklyScheduledWorkHours')
		Set @FieldNum = 'Left(' + @FieldNum + ' ,25) '
			
	if Upper(@FieldName) = Upper('EmployeeTaxpayerID')
		Set @FieldNum = 'Left(' + @FieldNum + ' ,25) '

	if @DateFormat = 0 
	Begin
		Set @DynamicInsertP2 = (Select isnull(@DynamicInsertP2 + ', ' + @FieldNum, @DynamicInsertP2))
	End else 
	Begin
		Set @DynamicInsertP2 = (Select isnull(@DynamicInsertP2 + ', Convert(VarChar,Cast(' + @FieldNum +' As Date),' + cast(@DateFormat as varchar) + ') ' , @DynamicInsertP2)) 
	End 

    Update @TableMapping Set Processed = 1 Where FieldName = @FieldName
End

-- Part 3 : Finish the insert side of the statement and start the Select side. 
Set @DynamicInsert = @DynamicInsert + ') Select GetDate(), ' + cast(@intJobID as varchar) + ', ' + cast(@intJobRunLogID as varchar) + ', 0, '  
+ cast(@intSystemID as varchar) + ', ' + cast(@intClientID as varchar) + ', ''D'', ''02'', ' + @varCustomerNumber 

-- Part 4 : If the FieldHeading is found  it will add the select Field to the select side of the statement. 
Set @DynamicInsert = @DynamicInsert + @DynamicInsertP2

-- Part 5 : Complete the statement
Set @DynamicInsert = @DynamicInsert + ' from DataIOGeneric where mapJobID = ' + cast(@intJobID as varchar) +' and mapRecordID <> ' + cast(@FirstRow as varchar)

if @DynamicInsert is Null and isNull(@intPrintOnly,0) = 0 
	Begin
		Set @varLogMsg = @varStoredProc + ' :: ' + 'Unable to Build Dynamic Insert to DataIOTCSDemo! Null value Returned!'
		GOTO ERRORHANDLER
	End 

SET @varLogMsg = 'Build Dynamic Insert'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR  


/******************************************************************
Show Results 
*******************************************************************/
if isNull(@intPrintOnly,0) = 1 
	Print @DynamicInsert
Else
	Execute(@DynamicInsert)

	SET @varLogMsg = 'Insert Data from DataIOGeneric to DataIOTCSDemo'
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR  

/****************************************************************************************
Update EmployeeID, EEID Type (if no EEID was found this should end up being the SSN) 
*****************************************************************************************/

Update DataIOTCSDemo 
Set EmployeeID = EmployeeTaxpayerID, EmployeeIDType = 'SSN'
where mapJobID = @intJobID and EmployeeID is Null

SET @varLogMsg = 'Update EmployeeID to SSN, where no EEID was found. Records updated: ' + CAST(@@ROWCOUNT as varChar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 




/****************************************************************************************

*****************************************************************************************/
Delete From @TableMapping
set @DynamicInsert = null

DECLARE @TCSCoverage_ConfigID as varchar(255) 
EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'TCSCoverage_TableMapping_ConfigID', @TCSCoverage_ConfigID OUTPUT  

Insert into @TableMapping (FieldName, FileFieldHeading, DateFormatNum, Processed)
Select Field1, Field2, Field3, 0 
From mapJobDataConfig where mapJobDataConfigDetailID = cast(@TCSCoverage_ConfigID as int) and ActiveConfiguration = 1 and mapJobID = @intJobID 

-- Part 1 : Start Insert Statment 
Set @DynamicInsert = 
	'Insert Into [dbo].[DataIOTCSCoverage] ([mapDataChangeDate], [mapJobID], [mapJobRunLogID], [mapDirectionFlag], [mapSystemID], [mapClientID], [RecordType], [CustomerNumber] '

Set @DynamicInsertP2 = '' 

-- Part 2 : If the FieldHeading is found it will add the insert Field to the Insert side of the statement. 
While (Select Count(*) From @TableMapping Where Processed = 0) > 0
Begin
    Select Top 1 @FieldName = FieldName From @TableMapping Where Processed = 0

	Set @FieldNum = Null 
	Select @FieldNum = FieldNum From @FileMapping where FieldHeading = (
						Select FileFieldHeading From @TableMapping Where FieldName = @FieldName)

	Print 'FieldNum: '  + @FieldNum + ', FieldName: '  + @FieldName
	Select FileFieldHeading From @TableMapping Where FieldName = @FieldName

	Set @DateFormat = (Select cast(isNull(DateFormatNum,0) as int) From @TableMapping Where FieldName = @FieldName)

	Set @DynamicInsert = (Select isnull((Select @DynamicInsert + ', [' + @FieldName + ']' From @FileMapping where FieldHeading =  (
						Select FileFieldHeading From @TableMapping Where FieldName = @FieldName )), @DynamicInsert))

	if @DateFormat = 0 
	Begin
		Set @DynamicInsertP2 = (Select isnull(@DynamicInsertP2 + ', ' + @FieldNum, @DynamicInsertP2))
	End else 
	Begin
		Set @DynamicInsertP2 = (Select isnull(@DynamicInsertP2 + ', Convert(VarChar,Cast(' + @FieldNum +' As Date),' + cast(@DateFormat as varchar) + ') ' , @DynamicInsertP2)) 
	End 

    Update @TableMapping Set Processed = 1 Where FieldName = @FieldName
End

-- Part 3 : Finish the insert side of the statement and start the Select side. 
Set @DynamicInsert = @DynamicInsert + ') Select GetDate(), ' + cast(@intJobID as varchar) + ', ' + cast(@intJobRunLogID as varchar) + ', 0, '  
+ cast(@intSystemID as varchar) + ', ' + cast(@intClientID as varchar) + ', ''D'', ''03'', ' + @varCustomerNumber 

-- Part 4 : If the FieldHeading is found  it will add the select Field to the select side of the statement. 
Set @DynamicInsert = @DynamicInsert + @DynamicInsertP2

-- Part 5 : Complete the statement
Set @DynamicInsert = @DynamicInsert + ' from DataIOGeneric where mapJobID = ' + cast(@intJobID as varchar) +' and mapRecordID <> ' + cast(@FirstRow as varchar)

if @DynamicInsert is Null and isNull(@intPrintOnly,0) = 0 
	Begin
		Set @varLogMsg = @varStoredProc + ' :: ' + 'Unable to Build Dynamic Insert to DataIOTCSDemo! Null value Returned!'
		GOTO ERRORHANDLER
	End 

SET @varLogMsg = 'Build Dynamic Insert'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR  


/******************************************************************
Show Results 
*******************************************************************/
if isNull(@intPrintOnly,0) = 1 
	Print @DynamicInsert
Else
	Execute(@DynamicInsert)

	SET @varLogMsg = 'Insert Data from DataIOGeneric to DataIOTCSDemo'
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR  


RETURN 

ERRORHANDLER:  
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varLogMsg, 0 ,0
	RAISERROR(@varLogMsg, 16, 1)     
	RETURN


go
dba.stagetodbo
go
