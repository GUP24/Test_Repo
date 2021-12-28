Create procedure [stage].[sp_br_eTemplate_UpdateEmailBody_PeaceHealth]
(
	@intJobsID 	 as int,
	@emailBodyID as int
)
AS
Begin
Begin Try 
/******************************************************************
Purpose :	This Proc will reset the Email Body to the base template.
Inputs  :   @intJobsID					=	Mapper Job ID
			@emailBodyID				=	email Body ID
					
Returns :   None

Authors	:	Séamus Cunningham		08/27/2019

History:	

Notes:
*******************************************************************/
DECLARE	@intError					int
DECLARE	@varMessage					varchar(255)
DECLARE	@varSPName					varchar(50)

Declare @varStoredProc				varchar(200) 
Declare @varLogMsg					varchar(500) 

DECLARE	@varStaticFileName			varchar(255)
DECLARE	@varStaticErrorFileName		varchar(255)
DECLARE @intDateFormat 				int

SELECT @varSPName = OBJECT_NAME(@@PROCID)

SET NOCOUNT ON

DECLARE @result								varchar(max) = ''
DECLARE @eTemplate							varchar(max) = ''
DECLARE @eTemplate_List_Number_of_Fields	varchar(max) = ''
DECLARE @eTemplateTitle						varchar(500) = ''
DECLARE @eTemplateEnv						varchar(50) = ''
DECLARE @eTemplateTCSJobID					varchar(10) = ''

/****************************************************************** 
Get Registry Keys
*******************************************************************/ 
Select @eTemplate = Content From mapJobsEmailBody WHERE Active = 1 AND emailBodyID = @emailBodyID
Select @eTemplate_List_Number_of_Fields = isnull(Value,1) From mapJobsRegistry WHERE KeyValue = 'Map_eTemplate_List_Number_of_Fields' and mapJobsID = @intJobsID  
Select @eTemplateTitle = Value From mapJobsRegistry WHERE KeyValue = 'Map_eTemplate_Title' and mapJobsID = @intJobsID  
Select @eTemplateTCSJobID = Value From mapJobsRegistry WHERE KeyValue = 'JobLogic_TCS_JobID' and mapJobsID = @intJobsID 
Select @eTemplateEnv = Value From mapJobsRegistry WHERE KeyValue = 'Map_eTemplate_Env' and mapJobsID = @intJobsID  

if @eTemplateEnv is null 
(Select @eTemplateEnv = DatabaseName From mapServerAddresses where mapServerAddressesID = 1)


/****************************************************************** 
Get List Header and Row HTML template, based on num of fields
*******************************************************************/

Declare @eTemplate_List_Row as Varchar(8000)  
Declare @eTemplate_List_Header as Varchar(8000)   

Declare @LCount as int = 1 

Set @eTemplate_List_Header	= '<tr class="con-b">'
Set @eTemplate_List_Row		= '<tr class="con-b">'


while (@LCount <= @eTemplate_List_Number_of_Fields)
	Begin 
		Set @eTemplate_List_Header = @eTemplate_List_Header + '<td><strong> [?H' + Cast(@LCount as Varchar) + '?]</strong></td>'
		Set @eTemplate_List_Row = @eTemplate_List_Row + '<td>[?F' + Cast(@LCount as Varchar) + '?]</td>'	
		Set @LCount = @LCount + 1
	End 
  
Set @eTemplate_List_Row = @eTemplate_List_Row + '</tr>'
Set @eTemplate_List_Header = @eTemplate_List_Header + '</tr>'

/*************************************************************************
Update Email Body

This section needs to be adjusted,
based on the number of fields that are to be returned.  
*************************************************************************/
Set @varLogMsg = 'Update Email Body'

SELECT @result = @result + T.J1 From 
(SELECT Distinct 
Replace(
Replace(
Replace(@eTemplate_List_Row,
	'[?F1?]',Field1),
	'[?F2?]',Field2),
	'[?F3?]',Field3) as J1

FROM DataIOGeneric_200
WHERE mapJobID = @intJobsID   
-- AND mapClientID = @intEmployersID  
AND mapDirectionFlag = 0    
AND mapErrorCode IS NULL 
AND mapRecordType in ('D')
) T

Select @eTemplate_List_Header = 
replace(Replace(Replace(@eTemplate_List_Header,
	'[?H1?]','Position Number'),
	'[?H2?]','Division'), 
	'[?H3?]','Report Group')

/*************************************************************************
*************************************************************************/

UPDATE EB          
	SET Content = replace(replace(replace(replace(replace(@eTemplate,'[?T1?]',@eTemplateTitle),'[?Env?]',@eTemplateEnv),'[?List?]',@result),'[?TCSJobID?]',@eTemplateTCSJobID),'[?Head?]',@eTemplate_List_Header)
From mapJobsEmailBody EB
Join mapJobsEmailBodySubjectToMappings EM 
	on EB.emailBodyID = EM.emailBodyID
	and EM.mapJobsId = @intJobsID
WHERE Active = 1 
AND EB.emailBodyID = @emailBodyID

EXEC sp_dp_LogDataProcessorState @intJobsID, -1, 0, @varSPName, @varLogMsg 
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
 EXEC sp_dp_LogDataProcessorState @intJobsID, -1, 0, @varStoredProc, @varLogMsg 

 RAISERROR(@varMessage, 16, 1)
 
End Catch 
End
Go
DBA.stagetodbo
Go

