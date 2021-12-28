Create Procedure [stage].sp_update_FileName_for_Aramark_CP01 (@intEmployersID As int, @intJobsID As int)  
  
As  
  
Begin  
  
/*  
** PRODUCTION DATE:  
**  
** CREATION DATE:	22-Mar-2011 
** AUTHOR:			Sean Macklin  
** PURPOSE:			To update a record from mapJobsFTP so that the file created has the year and quarter as part of it.
**  
** MODIFICATION HISTORY:  
**  
*/  


Set NoCount On  

Select @intEmployersID  = 20002,
	   @intJobsID = 1503
  
Declare @QDate Datetime
Declare @QYear Int
Declare @QNumber Int
Declare @FileName Char(4)

Set @QDate = DateAdd (quarter, -1, GetDate())
Set @FileName = Cast (DatePart (Quarter,@QDate) As Char(1)) + 'Q' + Cast (DatePart (Year,@QDate) % 100 As Char(2))

Select @QDate, @FileName

Update FC
	Set FileName = @FileName
From mapFileCreator As FC  
Where mapJobsID = @intJobsID  

End  
Go

EXEC DBA.StageToDbo 
Go
