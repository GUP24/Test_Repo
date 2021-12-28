CREATE PROCEDURE stage.sp_JobLogic_ETS_EOI_Letters_AMS
(    
 @intClientID  as int,    
 @intJobID   as int,    
 @intSystemID  as int,    
 @intJobRunLogID  as int,    
 @intTestMode  as int,    
 @intAuditMode  as int,    
 @intTrackChanges as int    
)
AS    
   
/******************************************************************    
Purpose : This Proc will run logic for ETS EOI PEL Letters (Non-Core Group)    
Returns : None    
Authors : Seamus Cunningham 2019-05-01    
History : 
Notes:    
    
*******************************************************************/    
    
DECLARE @intError  int    
DECLARE @varMessage  varchar(255)    
DECLARE @varSPName  varchar(50)    
    
DECLARE @varStoredProc varchar(200)    
DECLARE @varLogMsg  varchar(500)    
    
DECLARE @intCurrentId int = 1    
DECLARE @varCurrentPol varchar(10)    
DECLARE @dtCurrentStart datetime    
DECLARE @dtCurrentEnd datetime    
    
/*    
DECLARE @intClientID  int    
DECLARE @intJobID   int    
DECLARE @intJobRunLogID  int    
DECLARE @intTestMode  int    
DECLARE @intAuditMode  int    
DECLARE @intTrackChanges int    
DECLARE @intSystemID  int    
    
SET  @intClientID  = 99999    
SET  @intJobID    = 6505    
SET  @intJobRunLogID  = -1    
SET  @intTestMode   = 1    
SET  @intAuditMode  = 0    
SET  @intTrackChanges = 0    
SEt  @intSystemID  = 3    
    
exec sp_JobLogic_ETS_EOI_Letters
       @intClientID    ,    
       @intJobID      ,    
       @intSystemID  ,    
       @intJobRunLogID  ,    
       @intTestMode    ,    
       @intAuditMode    ,    
       @intTrackChanges    
*/    
    
BEGIN TRY    
SET @varStoredProc  = OBJECT_NAME(@@PROCID)   
  
Declare @Rundate as Date = GetDate()

Declare @BusinessDL_SendTo as varchar(8000) = 
	isnull((Select value from mapJobsRegistry where Keyvalue = 'varEmail_Burst_SendTo_BusinessDL' and mapJobsID = @intJobID),'')

/*************************************************************************    
Update Employer Names (Uses Data from DB2) TASK0425031
*************************************************************************/    
    
SET  @varLogMsg = 'Update Employer Names: '   

Update PA
Set PA.EmployerName = Rtrim(ETS.EmployerName)
From ETS_EOIDecisionsEmail ETS
Left Join ETS_EOIDecisionsEmailAddress PA
On PA.mapJobID = ETS.mapJobID
and PA.PolicyNumber = ETS.PolicyNumber
and PA.Division = ETS.Division
Where ETS.mapJobID = @intJobID

SET  @varLogMsg = @varLogMsg + Cast(@@RowCount as varchar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 

/* Add Missing Employer Names to ETS_EOIDecisionsEmailAddress */

SET  @varLogMsg = 'Add Missing Employer Names: '   

insert into ETS_EOIDecisionsEmailAddress
Select Distinct  
@intJobID as  mapJobID,
ETS.PolicyNumber,
ETS.Division,
Null as DivisionName,
Rtrim(ETS.EmployerName) as EmployerName,
'' as EmployerAdditionalinfo,
NULL as DivisionContact,	
NULL as ContactEmail
From ETS_EOIDecisionsEmail ETS
Left Join ETS_EOIDecisionsEmailAddress PA
On PA.mapJobID = ETS.mapJobID
and PA.PolicyNumber = ETS.PolicyNumber
and PA.Division = ETS.Division
Where ETS.mapJobID = @intJobID
and  PA.PolicyNumber is null
and  ETS.PolicyNumber is not null

SET  @varLogMsg = @varLogMsg + Cast(@@RowCount as varchar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    

/*************************************************************************    
 Get list of Employee eMails  
*************************************************************************/    
    
SET  @varLogMsg = 'Get List of Employee eMails: '     

SELECT DISTINCT 
	ETS.mapJobID, 
	ETS.ETSIdentifier, 
	EEEmail.EE_EmailAddress, 
	ETS.PolicyNumber, 
	Max(ETS.Division) Division,
	Max(ETS.StatusDate) as MaxStatusDate

into #TmpEE
From ETS_EOIDecisionsEmail ETS

Left Join ETS_EOIDecisionsEmailAddress PAEmail
	On	ETS.mapJobID = PAEmail.mapJobID
	And	ETS.PolicyNumber = PAEmail.PolicyNumber
	And	ETS.Division = PAEmail.Division

Left Join [ETS_EOI_EE_EmailAddress] EEEmail
	On	ETS.mapJobID = EEEmail.mapJobID
	And ETS.EE_StakeholderID = EEEmail.SubscriberID
Where 
ETS.mapJobID = @intJobID and 
EEEmail.EE_EmailAddress is not null and 
isnull(EEEmail.EE_EmailAddress,'') like '%@%'

Group by 
	ETS.mapJobID, ETS.ETSIdentifier, EEEmail.EE_EmailAddress, ETS.PolicyNumber
  
SET  @varLogMsg = @varLogMsg + Cast(@@RowCount as varchar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    

/*************************************************************************    
 Get list of Plan Admin eMails  
*************************************************************************/  
SET  @varLogMsg = 'Get list of Plan Admin eMails: ' 

SELECT DISTINCT 
	ETS.mapJobID, 
	Replace (Replace (IsNull (PAEmail.ContactEmail,''),';ALL OTHER CORRESPONDENCE',''),'*','') as ContactEmail, 
	ETS.PolicyNumber,  
	ETS.Division,
	RTrim(PAEmail.EmployerName) as EmployerName

into #TmpPA
From ETS_EOIDecisionsEmail ETS

Left Join ETS_EOIDecisionsEmailAddress PAEmail
	On	ETS.mapJobID = PAEmail.mapJobID
	And	ETS.PolicyNumber = PAEmail.PolicyNumber
	And	ETS.Division = PAEmail.Division

Where 
	ETS.mapJobID = @intJobID
	
Group by
ETS.mapJobID, ETS.PolicyNumber, ETS.Division, PAEmail.EmployerName, PAEmail.ContactEmail


SET  @varLogMsg = @varLogMsg + Cast(@@RowCount as varchar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    


/*************************************************************************    
Load Data to DataIOGeneric_1
*************************************************************************/  
SET  @varLogMsg = 'Load Data to DataIOGeneric_1 : ' 

INSERT INTO DataIOGeneric_1
(
	 mapDataChangeDate
	,mapJobID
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
	,Field7
	,Field8 
	,Field9 
	,Field10
	,Field11
	,Field12
	,Field13
	,Field14
	,Field15
	,Field16
	,Field17
	,Field18
)
Select Distinct 

	GetDate(),
	@intJobID,
	@intJobRunLogID,
	'0',
	@intSystemID,
	@intClientID,
	
	Case 
	
	When	isnull(EE.EE_EmailAddress,'') <> ''	
			and isnull(EE.EE_EmailAddress,'') LIKE '%_@__%.__%' 
			and isnull(EE.EE_EmailAddress,'') NOT LIKE '%@@%' 
	Then 'EE'
	
	When	isnull(PA.ContactEmail,'') <> '' 
			and isnull(PA.ContactEmail,'') LIKE '%_@__%.__%' 
			and isnull(PA.ContactEmail,'') NOT LIKE '%@@%' 
	Then 'PA'

	Else 'PA' End																as RecordType, 

	ETS.StakeholderID															as KeyField1,
	Right (('00000000') + Cast (isnull(ETS.PolicyNumber,'') As Varchar),8)  + '-' + Right('0000' + isnull(cast(ETS.Division as varchar),''),4)	as KeyField2,
	Cast(isnull(ETS.ETSIdentifier,'') As Varchar) + '-' + Right('00000' + isnull(cast(ETS.ProductIdentifier as varchar),''),5)					as KeyField3,  

	Cast(ETS.StatusDate as Date) as StatusDate,																							-- Field1 
	DATEDIFF(Day, Cast(ETS.StatusDate as Date), @Rundate) AS StatusDays,																				-- Field2 
	
	Right (('00000000') + Cast (isnull(ETS.PolicyNumber,'') As Varchar),8) as PolicyNumber,												-- Field3 
	Right('0000' + isnull(cast(ETS.Division as varchar),''),4) as  Division,  															-- Field4 
	ETS.StakeholderID,																													-- Field5 
	
	rtrim(isnull(PA.EmployerName,'')),																									-- Field6 

	Case When ETS.RelationshipType = 'EE' then
	rtrim(isnull(ETS.LastName,'')) + ', ' + rtrim(isnull(ETS.FirstName,''))  
	Else 
	rtrim(isnull(ETS.DepLastName,'')) + ', ' + rtrim(isnull(ETS.DepFirstName,''))  
	End		as EE_Name, 																												-- Field7 
	
	
	ETS.RelationshipType,																			 									-- Field8 
	isnull(P.DecodeValue,ETS.ProductIdentifier) as beneft,																				-- Field9 

	Right (('00000000') + Cast (isnull(ETS.PolicyNumber,'') As Varchar),8)  + '-' + Right('0000' + isnull(cast(ETS.Division as varchar),''),4) as PolicyDiv,	-- Field10

		Case 
		when	/*Valid Mail Address*/
				( 
					Len(rtrim(isnull(ETS.Address1,'')))	> 0 and 
					Len(rtrim(isnull(ETS.City,'')))		> 0 and 
					Len(rtrim(isnull(ETS.State,'')))	> 0 and 
					Len(rtrim(isnull(ETS.ZipCode,'')))	> 0  
				)
				/*Valid e-Mail */
				or Len(rtrim(isnull(EE.EE_EmailAddress,'')))>0 
				then @BusinessDL_SendTo                     
				else '' end					as PA_ContactEmail,																				-- Field11 

	rtrim(isnull(EE.EE_EmailAddress,''))	as EE_ContactEmail,																				-- Field12

	ETS.C_RSN_EOI																															-- Field13
	,ETS.ETSIdentifier																														-- Field14
	,EE.MaxStatusDate																														-- Field15			
	,DATEDIFF(Day, Cast(EE.MaxStatusDate as Date), @Rundate) AS MaxStatusDays																-- Field16
	,ETS.C_SRC_SUB

	, 	Case	when	/*Valid Postal Address*/
		( 
			Len(rtrim(isnull(ETS.Address1,'')))	> 0 and 
			Len(rtrim(isnull(ETS.City,'')))		> 0 and 
			Len(rtrim(isnull(ETS.State,'')))	> 0 and 
			Len(rtrim(isnull(ETS.ZipCode,'')))	> 0  
		)
		then 'True'                     
		else 'False' end As ValidAddress	

from ETS_EOIDecisionsEmail ETS 

Left Join #TmpPA PA 
On	ETS.mapJobID = PA.mapJobID
	And	ETS.PolicyNumber = PA.PolicyNumber
	And	ETS.Division = PA.Division 

Left Join #TmpEE EE
On	ETS.mapJobID = EE.mapJobID
	And	ETS.ETSIdentifier = EE.ETSIdentifier

Left Join (Select * from Conversion where MapJobsID = @intJobID and TableName = 'DataIOGeneric_1' and ColumnName = 'Field9') P
On P.CodeValue = ETS.ProductIdentifier

Where ETS.mapJobID = @intJobID  

Order by Right (('00000000') + Cast (isnull(ETS.PolicyNumber,'') As Varchar),8),Right('0000' + isnull(cast(ETS.Division as varchar),''),4), ETS.StakeholderID


SET  @varLogMsg = @varLogMsg + Cast(@@RowCount as varchar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    

/*************************************************************************    
Get Communication Dates from Archive 
*************************************************************************/  
SET  @varLogMsg = 'Get Communication Dates : ' 

Declare @intArchiveId as int 
Select @intArchiveId = isnull(Value,-1) from mapJobsRegistry where mapJobsID = @intJobID  and KeyValue = 'RestoreArchiveFromLoadLogID'

Select Distinct 
	KeyField1,
	KeyField2,
	KeyField3,
	Field60		as EE_Initial,	 
	Field61		as EE_Reminder,	
	Field62		as EE_Final
into #Tmp_C_Dates
From 
	ArchiveDataIOGeneric_1History H
Where 
	H.mapJobID = @intJobID  
	AND H.mapArchiveBeginLogID <= @intArchiveId
	AND H.mapArchiveEndLogID	 >= @intArchiveId
	AND H.mapDirectionFlag	 =	0

Update D
	Set D.Field60 = C.EE_Initial,
	D.Field61 = C.EE_Reminder,
	D.Field62 = C.EE_Final
From 
	DataIOGeneric_1 D

	Left Join #Tmp_C_Dates C
		On  D.KeyField1 = C.KeyField1
		and D.KeyField2 = C.KeyField2
		and D.KeyField3 = C.KeyField3
Where 
	D.mapJobID = @intJobID  
	and D.mapErrorCode is null
	and C.KeyField1 is not null

SET  @varLogMsg = @varLogMsg + Cast(@@RowCount as varchar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    

/*************************************************************************    
Get Today's Final EE comunications 
*************************************************************************/ 
SET  @varLogMsg = 'Final EE comunications : ' 

Update D  
	Set D.Field62 = Cast(@Rundate as Date)  
From DataIOGeneric_1 D
Where
	mapJobID =   @intJobID
	and mapRecordType in ('EE') 
	and D.mapErrorCode is null 
	and	D.Field60 is not null
	and D.Field61 is not null
	and D.Field62 is null
	and D.Field16 >= 30						/*(Days after status date)*/

SET  @varLogMsg = @varLogMsg + Cast(@@RowCount as varchar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    

/*************************************************************************    
Get Today's Reminder EE comunications 
*************************************************************************/ 
SET  @varLogMsg = 'Reminder EE comunications : ' 

Update D
	Set D.Field61 = Cast(@Rundate as Date)  
From DataIOGeneric_1 D
Where
	mapJobID =   @intJobID
	and mapRecordType in ('EE') 
	and D.mapErrorCode is null 
	and	D.Field60 is not null
	and	D.Field61 is null
	and D.Field62 is null
	and D.Field16 >= 20						/*(Days after status date)*/

SET  @varLogMsg = @varLogMsg + Cast(@@RowCount as varchar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    

/*************************************************************************    
Get Today's Initial EE comunications 
*************************************************************************/  
SET  @varLogMsg = 'Initial EE comunications  : ' 

Update D 
	Set D.Field60 = Cast(@Rundate as Date)  
From DataIOGeneric_1 D
Where
	mapJobID =   @intJobID
	and mapRecordType in ('EE') 
	and D.mapErrorCode is null 
	and	D.Field60 is null
	and	D.Field61 is null
	and D.Field62 is null

SET  @varLogMsg = @varLogMsg + Cast(@@RowCount as varchar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    

/*************************************************************************    
Get Today's Initial PA comunications 
*************************************************************************/  
SET  @varLogMsg = 'Initial PA comunications  : ' 

Update D 
	Set D.Field60 = Cast(@Rundate as Date)  
From DataIOGeneric_1 D
Where
	mapJobID =   @intJobID
	and mapRecordType in ('PA') 
	and D.mapErrorCode is null 
	and	D.Field60 is null

SET  @varLogMsg = @varLogMsg + Cast(@@RowCount as varchar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    

END TRY    

/*************************************************************************    
*************************************************************************/  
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
END CATCH

go
dba.stagetodbo
go
