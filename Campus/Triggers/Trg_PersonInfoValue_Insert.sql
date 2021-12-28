/*--Modification History -------------------------------------------------------------------------------------
06/03/2004	kbeke		On insert, if username/pw does not exist for person
    and the Username create type is 4 (based on InfoField8), then call
	exec dbo.Stp_CreateUserNamePasswordForPersons @PersonsId
02/27/2008	BViall		Added Trigger Bypass code (TD #8439)
-----------------------------------------------------------------------------------------------------------------------*/

ALTER TRIGGER [Trg_PersonInfoValue_Insert] ON dbo.PersonInfoValue
FOR INSERT
AS

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

    declare @PersonsID int, @LogonID int, @UserName varchar(50), @EmployersID int,
        @UserPwdID int

    set @UserPwdID = 0

    select @PersonsID = piv.PersonsID, @LogonID = p.LogonID, @UserName = p.UserName,
        @EmployersID = p.EmployersID
    from Inserted piv inner join Persons p on piv.PersonsID = p.PersonsID

    select @UserPwdID = UserPasswordID
    from EmployerUserPassword
    where EmployersID = @EmployersID and UserPasswordFlag = 0

    if @UserPwdID = 4 -- uses InfoField8
        and (@UserName is null and (@LogonID is null or @LogonID <= 0))
        begin
            exec dbo.Stp_CreateUserNamePasswordForPersons @PersonsId
        end

END