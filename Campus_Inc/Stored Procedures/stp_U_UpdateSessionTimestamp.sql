CREATE PROCEDURE [stage].[stp_U_UpdateSessionTimestamp]
	 @SessionID uniqueidentifier
AS
update	SessionsSE
set 	SessionLastAccessed = GetDate()
where	SessionID = @SessionID

