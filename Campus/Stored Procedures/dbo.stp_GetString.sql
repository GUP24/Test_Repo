if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_GetString]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_GetString]
GO
/********************************************************************************
FOR:		[Getting only string value, Discard any special characters]
CAMPUS VERSION: [4.5]
DATE CREATED:	[Sep 18th,02]
AUTHOR: 	[Subhash Darisipudi]

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
[Date]	   [Your Name]         [Description of Change]

********************************************************************************/


CREATE PROCEDURE dbo.stp_GetString
(
@instring varchar(50), @outstring varchar(50) output
)

WITH ENCRYPTION
AS

SET NOCOUNT ON

-- Create the variables for the current position of the character string 
-- and for the character string.

DECLARE @position int, @character int

-- Initialize the variables.

select @position = 1, @outstring = ''
set @instring = replace(replace(@instring,"'",''),'"','')

WHILE @position <= LEN(@instring)

    BEGIN

	set @character = ASCII(SUBSTRING(@instring, @position, 1))
	if ((@character between 48 and 57) or (@character between 65 and 90) or (@character between 97 and 122))
		begin
			set @outstring = @outstring + Char(@character)
		end

	set @position = @position + 1

    END


SET NOCOUNT OFF


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[stp_GetString]  TO [eeCampus]
GO