Create Procedure [Stage].[sp_EOI_PEL_Email_Burst]	( @intJobID int )
As
Begin
/******************************************************************    
Purpose : This Proc will return a list of emails that are to be sent 
Returns : None    
Authors : Seamus Cunningham 2019-05-01    
History : 
Notes:    
    
*******************************************************************/   
Select 
	EmailTo,
	FileName,
	FileCompression,
	EmailTypeID,
	EmailBcc,
	EmailSubject,	
	EmailBody

 from [ETS_EOI_EmailsToSend] 
 where MapJobid = @intJobID and cast(DataLoadDate as date) = cast(getdate() as date) and mapErrorCode is null
 Order by RowNumber 

End
Go
DBA.StageToDBO
GO


