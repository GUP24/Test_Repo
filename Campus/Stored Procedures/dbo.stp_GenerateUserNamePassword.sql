if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_GenerateUserNamePassword]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_GenerateUserNamePassword]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		[For Generating New User Name And Password]
CAMPUS VERSION: [4.5]
DATE CREATED:	[July 27th,2002]
AUTHOR: 	[Subhash Darisipudi]
DESCRIPTION	Will generate User name and Password for employee based on the 
		User name and Password rule defined for employer
MODIFICATION HISTORY:
DATE       	MODIFIED BY    	DESCRIPTION
7/8/2004	CKnight		TD #876 - Removed "-" from output on type 4.
________________________________________________________________________________
[Date]	   [Your Name]         [Description of Change]

********************************************************************************/

CREATE PROCEDURE dbo.Stp_GenerateUserNamePassword
(
@intEmpID int, @intPersonsID int, @intGenTypeFlag int , @RetVal varchar(50) output
)

AS


/*
@intGenTypeFlag:
UserNames:
1 - <CompanyID><employee ssn>	- DEFAULT
2 - <CompanyID><Last Name><last 4 digits of ssn>
3 - <employee email address>
4 - <companyID><compnay provided value>
Passwords:
5 - <1st 4 Characters of last name><last 4 digits of ssn>	- DEFAULT
6 - <4 digit birth year><last 4 digits of ssn>
7 - <First letter first name><First letter last name><6 digit birthdate mmddyy>
8 - <first initial><last name><4 digit birth year>
*/

Declare  	@CompID varchar(8), @ssn varchar(11), @lname varchar(50), 
		@infoID varchar(200), @dob smalldatetime, @fname varchar(50), 
		@tempVal varchar(50)

if (@intGenTypeFlag = 1)
begin
	select @CompID = E.UniqueKey, @ssn = P.SSN from Persons P inner join Employers E 
		on P.EmployersID = E.EmployersID and P.PersonsID = @intPersonsID
	select @RetVal =  @CompID + left(@ssn,3) + substring(@ssn,5,2) + right(@ssn,4)	-- Output
end
else if (@intGenTypeFlag = 2)
begin
	select @CompID = E.UniqueKey, @lname = P.lastname, @ssn = P.SSN from Persons P inner join Employers E 
			on P.EmployersID = E.EmployersID and P.PersonsID = @intPersonsID
	exec stp_GetString @lname, @lname output
	select @RetVal = @CompID + @lname + right(@ssn,4)	-- Output
end
else if (@intGenTypeFlag = 3)
begin
	select @RetVal =  email from Persons where PersonsID = @intPersonsID	--Output
end
else if (@intGenTypeFlag = 4)
begin
	select @CompID = E.UniqueKey, @infoID = PIV.InfoField8 from PersonInfoValue PIV  inner join Employers E
		on PIV.EmployersID = E.EmployersID and PIV.PersonsID = @intPersonsID
	select @RetVal =  @CompID + left(@InfoID,40)	-- Output
end
else if (@intGenTypeFlag = 5)
begin
	select @lname = lastname, @ssn = ssn from Persons where PersonsID = @intPersonsID
	exec stp_GetString @lname, @lname output
	select @RetVal =  left(@lname,4) + right(@ssn, 4)	-- Output
end
else if (@intGenTypeFlag = 6)
begin
	select @dob = DateOfBirth, @ssn = ssn from Persons where PersonsID = @intPersonsID
	select @RetVal =  cast(datepart(yyyy, @dob) as varchar(4)) + right(@ssn,4)	-- Output
end
else if (@intGenTypeFlag = 7)
begin
	select @fname = firstname, @lname = lastname, @dob = DateOfBirth from Persons where PersonsID = @intPersonsID
	exec stp_GetString @fname, @fname output
	exec stp_GetString @lname, @lname output
	select @tempVal =  left(@fname,1) + left(@lname,1) 
	if (datepart(m,@dob) < 10)
		select @tempVal = @tempVal + "0" + cast(datepart(m,@dob) as varchar(1))
	else
		select @tempVal = @tempVal + cast(datepart(m,@dob) as varchar(2))
	if (datepart(d,@dob) < 10)
		select @tempVal = @tempVal + "0" + cast(datepart(d,@dob) as varchar(1))
	else
		select @tempVal = @tempVal + cast(datepart(d,@dob) as varchar(2))
	if (datepart(yy,@dob) < 99)
		select @tempVal = @tempVal + "19" + cast(datepart(yy,@dob) as varchar(2))
	else
		select @tempVal = @tempVal + cast(datepart(yy,@dob) as varchar(4))
	
	select @RetVal = @tempVal	--Output
end
else if (@intGenTypeFlag = 8)
begin
	select @fname = firstname, @lname = lastname, @dob = DateOfBirth from Persons where PersonsID = @intPersonsID
	exec stp_GetString @fname, @fname output
	exec stp_GetString @lname, @lname output
	select @RetVal =  left(@fname,1) + @lname + cast(datepart(yy,@dob) as varchar(4))	--Output
end
else
begin
	select @CompID = E.UniqueKey, @ssn = P.SSN from Persons P inner join Employers E 
		on P.EmployersID = E.EmployersID and P.PersonsID = @intPersonsID
	select @RetVal =  @CompID + @ssn	-- Output
end


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
