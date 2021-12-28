Create procedure [stage].[sp_br_eTemplate_UpdateEmailBody_NewDivReport_Success]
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

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

Declare @varStoredProc		varchar(200) 
Declare @varLogMsg			varchar(500) 

DECLARE	@varStaticFileName			varchar(255)
DECLARE	@varStaticErrorFileName		varchar(255)
DECLARE @intDateFormat 				int

SELECT @varSPName = OBJECT_NAME(@@PROCID)

SET NOCOUNT ON

DECLARE @result						as varchar(max) = ''
DECLARE @eTemplate					as varchar(max) = ''
DECLARE @eTemplateFileDropLocation	as varchar(5000) = ''
DECLARE @eTemplateCurrentMaxDIV		as varchar(500) = ''  
 
/****************************************************************** 
Get Registry Keys
*******************************************************************/ 
Select @eTemplate = Content From mapJobsEmailBody WHERE Active = 1 AND emailBodyID = @emailBodyID
Select @eTemplateFileDropLocation = Value From mapJobsRegistry WHERE KeyValue = 'Map_eTemplate_FileDropLocation' and mapJobsID = @intJobsID  
Select @eTemplateCurrentMaxDIV = Value From mapJobsRegistry WHERE KeyValue = 'Map_eTemplate_CurrentMaxDIV' and mapJobsID = @intJobsID  

/****************************************************************** 
Set Placeholders  
*******************************************************************/ 
DECLARE @TmpFileDropLocation		as varchar(8000) = ''
DECLARE @TmpMaxDiv					as varchar(8000) = ''

if @eTemplateFileDropLocation is not null
	set @TmpFileDropLocation = Replace(Replace( 
	'</br><p>
	When this file has been updated, </br> it should be placed in the following folder for automated processing: </br> 
	<a href="file:<!––FilePath1––>"><!––FilePath2––></a> 
	</p>','<!––FilePath1––>',  Replace(@eTemplateFileDropLocation,'\','/')),'<!––FilePath2––>',@eTemplateFileDropLocation) 
else 
	set @TmpFileDropLocation = '' 

if @eTemplateCurrentMaxDIV is not null
	set @TmpMaxDiv = Replace(
	'</br><p> NOTE: The current max Division Number in the config table is <!––MaxDiv––> </p>','<!––MaxDiv––>',@eTemplateCurrentMaxDIV)
else 
	set @eTemplateCurrentMaxDIV = ''

/*************************************************************************
Update Email Body
*************************************************************************/
Set @varLogMsg = 'Update Email Body'

UPDATE EB          
	SET Content = replace(replace(@eTemplate,'<!––FileDropLocation––>',@TmpFileDropLocation),'<!––MaxDivisionNumber––>',@TmpMaxDiv)  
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
DBA.StagetoDBO
GO
