if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_GetStartHereMessageForEmployee]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_GetStartHereMessageForEmployee]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		[Based on feature avalable to employee, Customize Start here message 
		from database ]
CAMPUS VERSION: [5.0]
DATE CREATED:	[10/14/2002]
AUTHOR: 	[Pradeep Kumar]

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
[Date]	   [Your Name]         [Description of Change]

********************************************************************************/

CREATE PROCEDURE dbo.Stp_GetStartHereMessageForEmployee
(
@intFeatureSum int,
@intEmployersID int, 
@strMessage varchar(550) output
)

WITH ENCRYPTION
AS
Declare @query nvarchar(1000)
Declare @paramdef nvarchar(500)
Declare @ConditionMet int
Declare @ValueRangeIn varchar(200)
Declare @eeStartHereMessageID int
Declare @IDValue int

Set @ConditionMet = 0
Set @IDValue = 0

Declare px cursor for
	Select eeStartHereMessageID, ValueRangeIn from eeStartHereMessage
Open Px
fetch next from px into @eeStartHereMessageID, @ValueRangeIn
while @@Fetch_Status = 0
	Begin
	If @ConditionMet = 0 
		Begin
        	set @query = N''+'if ' + convert(nvarchar(10),@intFeatureSum) + ' in ' + ltrim(@ValueRangeIn) + char(13) + ' set @ConditionMet = 1'
        	set @paramdef = N''+'@ConditionMet int OUTPUT '
		--Select @Query, @ParamDef
        	exec sp_executesql @query, @paramdef, @ConditionMet output
		if @ConditionMet = 1
			Set @IDValue = @eeStartHereMessageID
		End
	fetch next from px into @eeStartHereMessageID, @ValueRangeIn
	end
Deallocate px
if (@IDValue = 0 or @IDValue is null)
	Begin
	Set @strMessage = 'No Message Configured for this combination'
	end
else
	Begin
	Select @strMessage = CustomizeMessage from StartHereCustomizeMessage where 
        EmployersID = @intEmployersID and eeStartHereMessageID = @IDValue
	End

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[Stp_GetStartHereMessageForEmployee]  TO [eeCampus]
GO
