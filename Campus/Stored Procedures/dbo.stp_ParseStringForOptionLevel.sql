if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_ParseStringForOptionLevel]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_ParseStringForOptionLevel]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		For parsing string for Option Level in Cost calculation and Person Option Level Save
CAMPUS VERSION: 5.0
DATE CREATED:	11/26/2002
AUTHOR: 	Pradeep Kumar

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
[Date]	   [Your Name]         [Description of Change]

********************************************************************************/
CREATE PROCEDURE dbo.stp_ParseStringForOptionLevel
(
@LevelString varchar(100),
@Level1ID int output,
@Level2ID int output,
@Level3ID int output,
@Level4ID int output,
@Level5ID int output,
@Level6ID int output,
@Level7ID int output,
@Level8ID int output,
@Level9ID int output
)
WITH ENCRYPTION
AS
Select 	@Level1ID = 0, @Level2ID = 0, @Level3ID = 0, @Level4ID = 0, @Level5ID = 0, @Level6ID = 0, 
	@Level7ID = 0, @Level8ID = 0, @Level9ID = 0

-- Level Option 1
if (CHARINDEX(":", @LevelString)) > 0 and len(@LevelString) > 0
	Begin
	Select @Level1ID = SUBSTRING(@LevelString, 1, CHARINDEX(":", @LevelString) -1)
	Select @LevelString = RIGHT(@LevelString, LEN(@LevelString) - CHARINDEX(":", @LevelString))
	End
Else if (CHARINDEX(":", @LevelString)) = 0 and len(@LevelString) > 0
	Begin
	Select @Level1ID = SUBSTRING(@LevelString, 1,len(@LevelString))
	Select @LevelString = ''
	End

-- Level Option 2
if (CHARINDEX(":", @LevelString)) > 0 and len(@LevelString) > 0
	Begin
	Select @Level2ID = SUBSTRING(@LevelString, 1, CHARINDEX(":", @LevelString) -1)
	Select @LevelString = RIGHT(@LevelString, LEN(@LevelString) - CHARINDEX(":", @LevelString))
	End
Else if (CHARINDEX(":", @LevelString)) = 0 and len(@LevelString) > 0
	Begin
	Select @Level2ID = SUBSTRING(@LevelString, 1,len(@LevelString))
	Select @LevelString = ''
	End

-- Level Option 3
if (CHARINDEX(":", @LevelString)) > 0 and len(@LevelString) > 0
	Begin
	Select @Level3ID = SUBSTRING(@LevelString, 1, CHARINDEX(":", @LevelString) -1)
	Select @LevelString = RIGHT(@LevelString, LEN(@LevelString) - CHARINDEX(":", @LevelString))
	End
Else if (CHARINDEX(":", @LevelString)) = 0 and len(@LevelString) > 0
	Begin
	Select @Level3ID = SUBSTRING(@LevelString, 1,len(@LevelString))
	Select @LevelString = ''
	End

-- Level Option 4
if (CHARINDEX(":", @LevelString)) > 0 and len(@LevelString) > 0
	Begin
	Select @Level4ID = SUBSTRING(@LevelString, 1, CHARINDEX(":", @LevelString) -1)
	Select @LevelString = RIGHT(@LevelString, LEN(@LevelString) - CHARINDEX(":", @LevelString))
	End
Else if (CHARINDEX(":", @LevelString)) = 0 and len(@LevelString) > 0
	Begin
	Select @Level4ID = SUBSTRING(@LevelString, 1,len(@LevelString))
	Select @LevelString = ''
	End

-- Level Option 5
if (CHARINDEX(":", @LevelString)) > 0 and len(@LevelString) > 0
	Begin
	Select @Level5ID = SUBSTRING(@LevelString, 1, CHARINDEX(":", @LevelString) -1)
	Select @LevelString = RIGHT(@LevelString, LEN(@LevelString) - CHARINDEX(":", @LevelString))
	End
Else if (CHARINDEX(":", @LevelString)) = 0 and len(@LevelString) > 0
	Begin
	Select @Level5ID = SUBSTRING(@LevelString, 1,len(@LevelString))
	Select @LevelString = ''
	End

-- Level Option 6
if (CHARINDEX(":", @LevelString)) > 0 and len(@LevelString) > 0
	Begin
	Select @Level6ID = SUBSTRING(@LevelString, 1, CHARINDEX(":", @LevelString) -1)
	Select @LevelString = RIGHT(@LevelString, LEN(@LevelString) - CHARINDEX(":", @LevelString))
	End
Else if (CHARINDEX(":", @LevelString)) = 0 and len(@LevelString) > 0
	Begin
	Select @Level6ID = SUBSTRING(@LevelString, 1,len(@LevelString))
	Select @LevelString = ''
	End

-- Level Option 7
if (CHARINDEX(":", @LevelString)) > 0 and len(@LevelString) > 0
	Begin
	Select @Level7ID = SUBSTRING(@LevelString, 1, CHARINDEX(":", @LevelString) -1)
	Select @LevelString = RIGHT(@LevelString, LEN(@LevelString) - CHARINDEX(":", @LevelString))
	End
Else if (CHARINDEX(":", @LevelString)) = 0 and len(@LevelString) > 0
	Begin
	Select @Level7ID = SUBSTRING(@LevelString, 1,len(@LevelString))
	Select @LevelString = ''
	End

-- Level Option 8
if (CHARINDEX(":", @LevelString)) > 0 and len(@LevelString) > 0
	Begin
	Select @Level8ID = SUBSTRING(@LevelString, 1, CHARINDEX(":", @LevelString) -1)
	Select @LevelString = RIGHT(@LevelString, LEN(@LevelString) - CHARINDEX(":", @LevelString))
	End
Else if (CHARINDEX(":", @LevelString)) = 0 and len(@LevelString) > 0
	Begin
	Select @Level8ID = SUBSTRING(@LevelString, 1,len(@LevelString))
	Select @LevelString = ''
	End

-- Level Option 9
if (CHARINDEX(":", @LevelString)) > 0 and len(@LevelString) > 0
	Begin
	Select @Level9ID = SUBSTRING(@LevelString, 1, CHARINDEX(":", @LevelString) -1)
	Select @LevelString = RIGHT(@LevelString, LEN(@LevelString) - CHARINDEX(":", @LevelString))
	End
Else if (CHARINDEX(":", @LevelString)) = 0 and len(@LevelString) > 0
	Begin
	Select @Level9ID = SUBSTRING(@LevelString, 1,len(@LevelString))
	Select @LevelString = ''
	End

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[stp_ParseStringForOptionLevel]  TO [eeCampus]
GO
